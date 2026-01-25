# frozen_string_literal: true

module Api
  module V1
    class TasksController < BaseController
      before_action :set_task, only: [ :start, :stop ]

      def index
        tasks = current_user.tasks.active.includes(:project).order(priority: :desc, due_date: :asc)

        render_success(
          tasks: tasks.map { |task| serialize_task(task) },
          currently_tracking: current_user.tracking_task&.id
        )
      end

      def start
        unless current_work_session&.active?
          return render_error("You must have an active work session to track tasks")
        end

        if current_user.tracking_task
          return render_error("You are already tracking a task. Stop it first.", status: :conflict)
        end

        unless @task.user_id == current_user.id
          return render_error("You can only track tasks assigned to you", status: :forbidden)
        end

        @task.start_tracking!(current_work_session)

        render_success(
          task: serialize_task(@task.reload),
          message: "Started tracking task"
        )
      end

      def stop
        unless @task.currently_tracking?
          return render_error("This task is not being tracked", status: :not_found)
        end

        entry = @task.current_time_entry
        unless entry&.user_id == current_user.id
          return render_error("You can only stop tracking your own tasks", status: :forbidden)
        end

        @task.stop_tracking!

        render_success(
          task: serialize_task(@task.reload),
          time_entry: {
            duration_seconds: entry.reload.duration_seconds,
            formatted_duration: entry.formatted_duration
          },
          message: "Stopped tracking task"
        )
      end

      private

      def set_task
        @task = Task.find(params[:id])
      end

      def serialize_task(task)
        {
          id: task.id,
          title: task.title,
          description: task.description,
          status: task.status,
          priority: task.priority,
          due_date: task.due_date&.iso8601,
          estimated_hours: task.estimated_hours,
          total_time_spent_seconds: task.total_time_spent,
          total_time_spent_hours: task.total_time_spent_hours,
          currently_tracking: task.currently_tracking?,
          project: task.project ? {
            id: task.project.id,
            name: task.project.name
          } : nil
        }
      end
    end
  end
end
