# frozen_string_literal: true

class NotificationChannel < ApplicationCable::Channel
  def subscribed
    stream_from "notifications_#{current_user.id}"

    # Send current unread count on subscription
    transmit({
      type: "connected",
      unread_count: current_user.unread_notifications_count
    })
  end

  def unsubscribed
    # Cleanup if needed
  end

  # Mark a single notification as read
  def mark_as_read(data)
    notification = current_user.notifications.find_by(id: data["notification_id"])
    return unless notification

    NotificationService.mark_as_read(notification)
  end

  # Mark all notifications as read
  def mark_all_as_read(_data)
    NotificationService.mark_all_as_read(current_user)
  end

  # Request recent notifications (for initial load or refresh)
  def fetch_recent(data)
    limit = [ data["limit"].to_i, 50 ].min
    limit = 10 if limit <= 0

    notifications = current_user.notifications
                                .recent
                                .limit(limit)
                                .map { |n| serialize_notification(n) }

    transmit({
      type: "recent_notifications",
      notifications: notifications,
      unread_count: current_user.unread_notifications_count
    })
  end

  private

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
end
