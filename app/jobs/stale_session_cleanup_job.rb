# frozen_string_literal: true

class StaleSessionCleanupJob < ApplicationJob
  queue_as :maintenance

  # Run every 15 minutes via sidekiq-cron
  def perform
    Rails.logger.info "Starting stale session cleanup..."
    
    # Find sessions that have been active/paused for too long without activity
    stale_threshold = 12.hours.ago
    heartbeat_threshold = 10.minutes.ago

    stale_sessions = WorkSession.where(status: [:active, :paused])
                                .where("started_at < ?", stale_threshold)

    stale_sessions.find_each do |session|
      # Check last activity
      last_activity = session.last_activity_at
      
      if last_activity.nil? || last_activity < heartbeat_threshold
        Rails.logger.info "Auto-completing stale session #{session.id} for user #{session.user_id}"
        
        session.complete!(notes: "Auto-completed due to inactivity")
        
        # Broadcast the session end event
        ActionCable.server.broadcast("sessions_global", {
          type: "session_event",
          data: {
            user_id: session.user_id,
            user_name: session.user.full_name,
            event: "shift_ended",
            reason: "auto_completed",
            timestamp: Time.current.iso8601
          }
        })
      end
    end

    Rails.logger.info "Stale session cleanup completed"
  end
end
