# frozen_string_literal: true

module Api
  module V1
    class ActivitiesController < BaseController
      def create
        unless current_work_session
          return render_error("You must have an active work session to log activities")
        end

        activity_type = params[:activity_type]
        unless ActivityLog.activity_types.key?(activity_type)
          return render_error("Invalid activity type", status: :bad_request)
        end

        activity_log = current_work_session.activity_logs.create!(
          user: current_user,
          activity_type: activity_type,
          metadata: params[:metadata] || {}
        )

        # Update session activity metrics
        update_session_metrics(params)

        render_success(
          activity: serialize_activity(activity_log),
          message: "Activity logged successfully"
        )
      end

      def heartbeat
        unless current_work_session
          return render_error("No active work session", status: :not_found)
        end

        # Update last activity timestamp
        current_work_session.activity_logs.create!(
          user: current_user,
          activity_type: :heartbeat,
          metadata: {
            mouse_clicks: params[:mouse_clicks].to_i,
            keystrokes: params[:keystrokes].to_i,
            active_window: params[:active_window],
            active_app: params[:active_app],
            idle_seconds: params[:idle_seconds].to_i
          }
        )

        # Update session idle time if user is idle
        if params[:idle_seconds].to_i > 180 # 3 minutes idle threshold
          current_work_session.increment!(:total_idle_seconds, params[:idle_seconds].to_i)
        end

        render_success(
          session_status: current_work_session.status,
          session_duration: current_work_session.duration,
          message: "Heartbeat received"
        )
      end

      private

      def update_session_metrics(params)
        # This could be expanded to track more detailed metrics
        # For now, we just ensure the session is being actively used
        return unless params[:is_active] == false

        idle_seconds = params[:idle_duration].to_i
        current_work_session.increment!(:total_idle_seconds, idle_seconds) if idle_seconds > 0
      end

      def serialize_activity(activity)
        {
          id: activity.id,
          activity_type: activity.activity_type,
          created_at: activity.created_at.iso8601,
          metadata: activity.metadata
        }
      end
    end
  end
end
