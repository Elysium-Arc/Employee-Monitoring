# frozen_string_literal: true

class BreakAlertJob < ApplicationJob
  queue_as :default

  # Default break threshold in minutes (used if user preference not set)
  DEFAULT_BREAK_THRESHOLD = 60

  def perform
    Rails.logger.info "Checking for extended breaks"

    notified_count = 0
    checked_count = 0

    # Find all active breaks
    WorkBreak.active.includes(work_session: { user: [ :department, :notification_preference ] }).find_each do |work_break|
      checked_count += 1

      session = work_break.work_session
      user = session.user
      department = user.department
      manager = department&.manager

      # Skip if no manager to notify
      next unless manager

      # Get threshold from manager's preferences
      threshold_minutes = manager.notification_preference&.break_threshold_minutes || DEFAULT_BREAK_THRESHOLD

      # Calculate break duration in minutes
      break_seconds = work_break.duration
      break_minutes = (break_seconds / 60.0).to_i

      # Check if break exceeds threshold
      next unless break_minutes >= threshold_minutes

      # Create notification (service handles duplicate prevention)
      notification = NotificationService.notify_extended_break(
        employee: user,
        break_minutes: break_minutes,
        work_break: work_break
      )

      if notification
        notified_count += 1
        Rails.logger.info "Extended break alert sent for user #{user.id} (#{break_minutes}m break)"
      end
    end

    Rails.logger.info "Break alert check completed. Checked: #{checked_count}, Notified: #{notified_count}"

    { checked: checked_count, notified: notified_count }
  end
end
