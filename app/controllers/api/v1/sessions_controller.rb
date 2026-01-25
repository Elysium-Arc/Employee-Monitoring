# frozen_string_literal: true

module Api
  module V1
    class SessionsController < BaseController
      def current
        if current_work_session
          render_success(session: serialize_session(current_work_session))
        else
          render_success(session: nil, message: "No active session")
        end
      end

      def start
        if current_user.working?
          return render_error("You already have an active work session", status: :conflict)
        end

        work_session = current_user.work_sessions.create!

        render_success(
          session: serialize_session(work_session),
          message: "Work session started"
        )
      end

      def end_session
        session = current_user.ongoing_session
        unless session
          return render_error("No active work session to end", status: :not_found)
        end

        notes = params[:notes]
        session.complete!(notes: notes)

        render_success(
          session: serialize_session(session.reload),
          message: "Work session ended"
        )
      end

      def pause
        unless current_work_session&.active?
          return render_error("No active work session to pause", status: :not_found)
        end

        current_work_session.pause!

        render_success(
          session: serialize_session(current_work_session.reload),
          message: "Work session paused"
        )
      end

      def resume
        session = current_user.ongoing_session
        unless session&.paused?
          return render_error("No paused work session to resume", status: :not_found)
        end

        session.resume!

        render_success(
          session: serialize_session(session.reload),
          message: "Work session resumed"
        )
      end

      private

      def serialize_session(session)
        {
          id: session.id,
          status: session.status,
          started_at: session.started_at.iso8601,
          ended_at: session.ended_at&.iso8601,
          duration_seconds: session.duration,
          formatted_duration: session.formatted_duration,
          total_active_seconds: session.total_active_seconds,
          total_idle_seconds: session.total_idle_seconds,
          screenshot_count: session.screenshot_count
        }
      end
    end
  end
end
