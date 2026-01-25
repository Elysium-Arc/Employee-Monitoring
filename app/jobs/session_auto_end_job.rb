# frozen_string_literal: true

class SessionAutoEndJob < ApplicationJob
  queue_as :maintenance

  # Hours after which a stale session should be auto-ended
  STALE_THRESHOLD_HOURS = 12

  def perform
    Rails.logger.info "Checking for stale sessions to auto-end"

    stale_sessions = WorkSession.active.where(
      "started_at < ?", STALE_THRESHOLD_HOURS.hours.ago
    )

    ended_count = 0
    error_count = 0

    stale_sessions.find_each do |session|
      # Check if there's been any recent activity
      if session.stale?(threshold_hours: STALE_THRESHOLD_HOURS)
        begin
          session.complete!(notes: "Auto-ended due to inactivity")

          # Log the auto-end activity
          ActivityLog.create!(
            user: session.user,
            work_session: session,
            activity_type: :session_end,
            metadata: {
              auto_ended: true,
              reason: "No activity for #{STALE_THRESHOLD_HOURS} hours"
            }
          )

          # Send notification to employee and manager
          NotificationService.notify_session_auto_ended(
            employee: session.user,
            work_session: session
          )

          ended_count += 1
          Rails.logger.info "Auto-ended stale session #{session.id} for user #{session.user_id}"
        rescue StandardError => e
          Rails.logger.error "Failed to auto-end session #{session.id}: #{e.message}"
          error_count += 1
        end
      end
    end

    Rails.logger.info "Session auto-end completed. Ended: #{ended_count}, Errors: #{error_count}"

    { ended: ended_count, errors: error_count }
  end
end
