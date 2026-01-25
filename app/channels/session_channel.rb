# frozen_string_literal: true

class SessionChannel < ApplicationCable::Channel
  def subscribed
    stream_from "session_#{current_user.id}"
    stream_from "sessions_global"
    
    # If user has department, stream department updates
    if current_user.department_id
      stream_from "sessions_department_#{current_user.department_id}"
    end
  end

  def unsubscribed
    # Cleanup if needed
  end

  # Called when user starts a shift
  def shift_started(data)
    session = current_user.current_session
    return unless session

    broadcast_session_event(:shift_started, session)
  end

  # Called when user pauses shift
  def shift_paused(data)
    session = current_user.ongoing_session
    return unless session&.paused?

    broadcast_session_event(:shift_paused, session)
  end

  # Called when user resumes shift
  def shift_resumed(data)
    session = current_user.current_session
    return unless session&.active?

    broadcast_session_event(:shift_resumed, session)
  end

  # Called when user ends shift
  def shift_ended(data)
    # Session is already completed at this point
    broadcast_session_event(:shift_ended, nil, {
      user_id: current_user.id,
      user_name: current_user.full_name,
      total_hours: current_user.today_worked_hours
    })
  end

  private

  def broadcast_session_event(event_type, session, extra_data = {})
    data = {
      user_id: current_user.id,
      user_name: current_user.full_name,
      department_id: current_user.department_id,
      event: event_type,
      timestamp: Time.current.iso8601
    }.merge(extra_data)

    if session
      data.merge!(
        session_id: session.id,
        session_status: session.status,
        started_at: session.started_at.iso8601,
        duration: session.duration,
        formatted_duration: session.formatted_duration
      )
    end

    # Broadcast to global channel
    ActionCable.server.broadcast("sessions_global", {
      type: "session_event",
      data: data
    })

    # Broadcast to department channel
    if current_user.department_id
      ActionCable.server.broadcast("sessions_department_#{current_user.department_id}", {
        type: "session_event",
        data: data
      })
    end
  end
end
