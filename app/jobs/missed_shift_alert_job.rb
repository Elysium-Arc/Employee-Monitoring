# frozen_string_literal: true

class MissedShiftAlertJob < ApplicationJob
  queue_as :default

  def perform
    Rails.logger.info "Checking for missed shifts"

    # Only run on weekdays
    unless Date.current.on_weekday?
      Rails.logger.info "Skipping missed shift check - weekend"
      return { checked: 0, notified: 0 }
    end

    notified_count = 0
    checked_count = 0

    # Process each department with shift settings
    Department.where.not(expected_shift_start: nil).includes(:manager).find_each do |department|
      manager = department.manager
      next unless manager

      # Check if we're past the grace period
      deadline = department.shift_deadline_time_today
      next unless deadline && Time.current > deadline

      # Find employees who haven't started their shift today
      department.employees_missing_shift.find_each do |employee|
        checked_count += 1

        # Check if we've already notified for this employee today
        existing_notification = Notification.where(
          recipient: manager,
          notification_type: :missed_shift,
          created_at: Time.current.beginning_of_day..
        ).where("metadata->>'employee_id' = ?", employee.id.to_s).exists?

        next if existing_notification

        # Create notification
        notification = NotificationService.notify_missed_shift(
          employee: employee,
          expected_time: department.shift_start_time_today
        )

        if notification
          notified_count += 1
          Rails.logger.info "Missed shift alert sent for user #{employee.id} in department #{department.id}"
        end
      end
    end

    Rails.logger.info "Missed shift check completed. Checked: #{checked_count}, Notified: #{notified_count}"

    { checked: checked_count, notified: notified_count }
  end
end
