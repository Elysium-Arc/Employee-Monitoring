# frozen_string_literal: true

class NotificationService
  class << self
    # Main entry point for creating notifications
    # Returns the notification if created, nil if skipped (preferences, duplicates, etc.)
    def create_notification(recipient:, notification_type:, title:, message: nil, actor: nil, notifiable: nil, metadata: {})
      return nil unless recipient
      return nil if should_skip?(recipient, notification_type, notifiable)

      notification = Notification.create!(
        recipient: recipient,
        actor: actor,
        notifiable: notifiable,
        notification_type: notification_type,
        title: title,
        message: message,
        metadata: metadata
      )

      broadcast_notification(notification)
      queue_email(notification) if should_email?(recipient, notification_type)

      notification
    rescue ActiveRecord::RecordInvalid => e
      Rails.logger.error("Failed to create notification: #{e.message}")
      nil
    end

    # Alert notifications for managers
    def notify_long_idle(employee:, idle_minutes:, work_session:)
      manager = employee.department&.manager
      return nil unless manager

      create_notification(
        recipient: manager,
        notification_type: :long_idle,
        title: "Long idle period detected",
        message: "#{employee.full_name} has been idle for #{idle_minutes} minutes.",
        actor: employee,
        notifiable: work_session,
        metadata: { idle_minutes: idle_minutes, employee_id: employee.id }
      )
    end

    def notify_missed_shift(employee:, expected_time:)
      manager = employee.department&.manager
      return nil unless manager

      create_notification(
        recipient: manager,
        notification_type: :missed_shift,
        title: "Missed shift",
        message: "#{employee.full_name} hasn't started their shift. Expected at #{expected_time.strftime('%H:%M')}.",
        actor: employee,
        metadata: { expected_time: expected_time.iso8601, employee_id: employee.id }
      )
    end

    def notify_extended_break(employee:, break_minutes:, work_break:)
      manager = employee.department&.manager
      return nil unless manager

      create_notification(
        recipient: manager,
        notification_type: :extended_break,
        title: "Extended break detected",
        message: "#{employee.full_name} has been on break for #{break_minutes} minutes.",
        actor: employee,
        notifiable: work_break,
        metadata: { break_minutes: break_minutes, employee_id: employee.id }
      )
    end

    def notify_session_auto_ended(employee:, work_session:)
      # Notify both the employee and their manager
      create_notification(
        recipient: employee,
        notification_type: :session_auto_ended,
        title: "Session automatically ended",
        message: "Your work session was automatically ended due to inactivity.",
        notifiable: work_session
      )

      manager = employee.department&.manager
      return unless manager

      create_notification(
        recipient: manager,
        notification_type: :session_auto_ended,
        title: "Session auto-ended",
        message: "#{employee.full_name}'s session was automatically ended due to inactivity.",
        actor: employee,
        notifiable: work_session,
        metadata: { employee_id: employee.id }
      )
    end

    # Time adjustment notifications
    def notify_adjustment_requested(adjustment:)
      # Notify the department manager (or admins)
      employee = adjustment.user
      manager = employee.department&.manager

      if manager
        create_notification(
          recipient: manager,
          notification_type: :adjustment_requested,
          title: "Time adjustment requested",
          message: "#{employee.full_name} has requested a time adjustment: #{adjustment.human_adjustment_type}",
          actor: employee,
          notifiable: adjustment,
          metadata: { adjustment_id: adjustment.id, adjustment_type: adjustment.adjustment_type }
        )
      end

      # Also notify all admins
      User.admins.active.find_each do |admin|
        next if admin == manager # Don't double-notify

        create_notification(
          recipient: admin,
          notification_type: :adjustment_requested,
          title: "Time adjustment requested",
          message: "#{employee.full_name} has requested a time adjustment: #{adjustment.human_adjustment_type}",
          actor: employee,
          notifiable: adjustment,
          metadata: { adjustment_id: adjustment.id, adjustment_type: adjustment.adjustment_type }
        )
      end
    end

    def notify_adjustment_approved(adjustment:)
      create_notification(
        recipient: adjustment.user,
        notification_type: :adjustment_approved,
        title: "Time adjustment approved",
        message: "Your time adjustment request has been approved by #{adjustment.reviewer.full_name}.",
        actor: adjustment.reviewer,
        notifiable: adjustment,
        metadata: { adjustment_id: adjustment.id }
      )
    end

    def notify_adjustment_rejected(adjustment:)
      message = "Your time adjustment request has been rejected by #{adjustment.reviewer.full_name}."
      message += " Notes: #{adjustment.reviewer_notes}" if adjustment.reviewer_notes.present?

      create_notification(
        recipient: adjustment.user,
        notification_type: :adjustment_rejected,
        title: "Time adjustment rejected",
        message: message,
        actor: adjustment.reviewer,
        notifiable: adjustment,
        metadata: { adjustment_id: adjustment.id, reviewer_notes: adjustment.reviewer_notes }
      )
    end

    # Mark notifications as read
    def mark_as_read(notification)
      notification.mark_as_read!
      broadcast_read_status(notification)
    end

    def mark_all_as_read(user)
      user.notifications.unread.update_all(read_at: Time.current)
      broadcast_unread_count(user)
    end

    private

    def should_skip?(recipient, notification_type, notifiable)
      preferences = recipient.notification_preference || recipient.build_notification_preference

      # Check if preference allows this notification
      return true unless preferences.should_notify?(notification_type, channel: :in_app)

      # Check for duplicate notifications (1 hour cooldown)
      return true if Notification.exists_recent?(
        recipient: recipient,
        notification_type: notification_type,
        notifiable: notifiable,
        cooldown_hours: 1
      )

      false
    end

    def should_email?(recipient, notification_type)
      preferences = recipient.notification_preference || recipient.build_notification_preference
      preferences.should_notify?(notification_type, channel: :email)
    end

    def broadcast_notification(notification)
      ActionCable.server.broadcast(
        "notifications_#{notification.recipient_id}",
        {
          type: "new_notification",
          notification: serialize_notification(notification),
          unread_count: notification.recipient.unread_notifications_count
        }
      )
    end

    def broadcast_read_status(notification)
      ActionCable.server.broadcast(
        "notifications_#{notification.recipient_id}",
        {
          type: "notification_read",
          notification_id: notification.id,
          unread_count: notification.recipient.unread_notifications_count
        }
      )
    end

    def broadcast_unread_count(user)
      ActionCable.server.broadcast(
        "notifications_#{user.id}",
        {
          type: "unread_count_updated",
          unread_count: user.unread_notifications_count
        }
      )
    end

    def serialize_notification(notification)
      {
        id: notification.id,
        notification_type: notification.notification_type,
        title: notification.title,
        message: notification.message,
        icon: notification.icon,
        color_class: notification.color_class,
        action_path: notification.action_path,
        read: notification.read?,
        created_at: notification.created_at.iso8601,
        time_ago: time_ago_in_words(notification.created_at)
      }
    end

    def time_ago_in_words(time)
      diff = Time.current - time

      if diff < 60
        "just now"
      elsif diff < 3600
        "#{(diff / 60).to_i}m ago"
      elsif diff < 86400
        "#{(diff / 3600).to_i}h ago"
      elsif diff < 604800
        "#{(diff / 86400).to_i}d ago"
      else
        time.strftime("%b %d")
      end
    end

    def queue_email(notification)
      # Email functionality is disabled by default
      # When enabled, this will queue the NotificationMailer
      # NotificationMailerJob.perform_later(notification.id)
      Rails.logger.info("Email notification skipped (disabled): #{notification.notification_type} for user #{notification.recipient_id}")
    end
  end
end
