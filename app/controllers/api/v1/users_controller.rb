# frozen_string_literal: true

module Api
  module V1
    class UsersController < BaseController
      def me
        render_success(
          user: {
            id: current_user.id,
            email: current_user.email,
            first_name: current_user.first_name,
            last_name: current_user.last_name,
            full_name: current_user.full_name,
            role: current_user.role,
            department: current_user.department&.name,
            active: current_user.active?,
            working: current_user.working?,
            current_session: current_work_session ? {
              id: current_work_session.id,
              status: current_work_session.status,
              started_at: current_work_session.started_at.iso8601,
              duration_seconds: current_work_session.duration
            } : nil,
            active_tasks_count: current_user.active_tasks.count,
            today_worked_hours: current_user.today_worked_hours
          }
        )
      end
    end
  end
end
