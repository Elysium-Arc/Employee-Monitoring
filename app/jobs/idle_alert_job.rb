# frozen_string_literal: true

class IdleAlertJob < ApplicationJob
  queue_as :default

  # Default idle threshold in minutes (used if user preference not set)
  DEFAULT_IDLE_THRESHOLD = 30

  def perform
    Rails.logger.info "Checking for idle employees"

    notified_count = 0
    checked_count = 0

    WorkSession.active.includes(user: [ :department, :notification_preference ]).find_each do |session|
      checked_count += 1
      user = session.user
      department = user.department
      manager = department&.manager

      # Skip if no manager to notify
      next unless manager

      # Get threshold from manager's preferences
      threshold_minutes = manager.notification_preference&.idle_threshold_minutes || DEFAULT_IDLE_THRESHOLD

      # Calculate idle time in minutes
      idle_seconds = session.idle_time_since_last_activity
      idle_minutes = (idle_seconds / 60.0).to_i

      # Check if idle time exceeds threshold
      next unless idle_minutes >= threshold_minutes

      # Create notification (service handles duplicate prevention)
      notification = NotificationService.notify_long_idle(
        employee: user,
        idle_minutes: idle_minutes,
        work_session: session
      )

      if notification
        notified_count += 1
        Rails.logger.info "Idle alert sent for user #{user.id} (#{idle_minutes}m idle)"
      end
    end

    Rails.logger.info "Idle alert check completed. Checked: #{checked_count}, Notified: #{notified_count}"

    { checked: checked_count, notified: notified_count }
  end
end
