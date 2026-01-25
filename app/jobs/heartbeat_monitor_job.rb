# frozen_string_literal: true

class HeartbeatMonitorJob < ApplicationJob
  queue_as :default

  # Run every 5 minutes to check for users who missed heartbeats
  def perform
    Rails.logger.info "Starting heartbeat monitor..."
    
    # Get all active sessions
    active_sessions = WorkSession.where(status: :active).includes(:user)
    
    active_sessions.find_each do |session|
      last_heartbeat = session.activity_logs.heartbeat.order(created_at: :desc).first
      
      if last_heartbeat.nil?
        # No heartbeat ever recorded, check session age
        if session.started_at < 5.minutes.ago
          mark_user_away(session)
        end
      elsif last_heartbeat.created_at < 3.minutes.ago
        # Last heartbeat was too long ago
        mark_user_away(session)
      end
    end

    Rails.logger.info "Heartbeat monitor completed"
  end

  private

  def mark_user_away(session)
    # Broadcast away status
    ActionCable.server.broadcast("presence_global", {
      type: "status_update",
      data: {
        user_id: session.user_id,
        user_name: session.user.full_name,
        status: "away",
        reason: "no_heartbeat",
        timestamp: Time.current.iso8601
      }
    })

    # Also broadcast to department if applicable
    if session.user.department_id
      ActionCable.server.broadcast("presence_department_#{session.user.department_id}", {
        type: "status_update",
        data: {
          user_id: session.user_id,
          user_name: session.user.full_name,
          status: "away",
          reason: "no_heartbeat",
          timestamp: Time.current.iso8601
        }
      })
    end
  end
end
