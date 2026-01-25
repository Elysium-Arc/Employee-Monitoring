# frozen_string_literal: true

class PresenceChannel < ApplicationCable::Channel
  def subscribed
    @user = current_user
    stream_from "presence_#{@user.id}"
    stream_from "presence_global"
    
    # Notify others that user is online
    broadcast_status(:online)
  end

  def unsubscribed
    broadcast_status(:offline)
  end

  def update_status(data)
    status = data["status"]&.to_sym
    return unless %i[online idle away].include?(status)

    broadcast_status(status)
  end

  def heartbeat(data)
    # Update user's last activity
    session = current_user.current_session
    return unless session

    idle_seconds = data["idle_seconds"].to_i
    
    # Determine status based on idle time
    status = if idle_seconds > 300 # 5 minutes
               :away
             elsif idle_seconds > 120 # 2 minutes
               :idle
             else
               :online
             end

    broadcast_status(status, {
      idle_seconds: idle_seconds,
      session_id: session.id,
      session_duration: session.duration
    })

    # Log heartbeat activity
    ActivityLog.log(
      user: current_user,
      activity_type: :heartbeat,
      work_session: session,
      metadata: { idle_seconds: idle_seconds, status: status }
    )
  end

  private

  def broadcast_status(status, extra_data = {})
    data = {
      user_id: @user.id,
      user_name: @user.full_name,
      status: status,
      timestamp: Time.current.iso8601
    }.merge(extra_data)

    # Broadcast to global channel for managers
    ActionCable.server.broadcast("presence_global", {
      type: "status_update",
      data: data
    })

    # Broadcast to department channel if user has department
    if @user.department_id
      ActionCable.server.broadcast("presence_department_#{@user.department_id}", {
        type: "status_update",
        data: data
      })
    end
  end
end
