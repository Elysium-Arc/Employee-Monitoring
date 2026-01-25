# frozen_string_literal: true

class TimeEntriesController < ApplicationController
  before_action :set_time_entry, only: [ :update, :stop ]

  def index
    @date = params[:date].present? ? Date.parse(params[:date]) : Date.current
    @view_type = params[:view] || "day"

    @time_entries = policy_scope(TaskTimeEntry, policy_scope_class: TimeEntryPolicy::Scope).includes(:task, :user)

    case @view_type
    when "week"
      @time_entries = @time_entries.by_week(@date)
    else
      @time_entries = @time_entries.by_date(@date)
    end

    @time_entries = @time_entries.recent

    @total_duration = @time_entries.completed.sum(:duration_seconds)
    @entries_count = @time_entries.count
    @task_entries_count = @time_entries.with_task.count
    @general_entries_count = @time_entries.without_task.count
  end

  def create
    @time_entry = current_user.task_time_entries.build(time_entry_params)
    @time_entry.work_session = current_user.ongoing_session

    authorize @time_entry, policy_class: TimeEntryPolicy

    respond_to do |format|
      if @time_entry.save
        format.html { redirect_to dashboard_path, notice: "Time tracking started." }
        format.turbo_stream
      else
        format.html { redirect_to dashboard_path, alert: @time_entry.errors.full_messages.to_sentence }
        format.turbo_stream { render turbo_stream: turbo_stream.replace("time_entry_widget", partial: "dashboard/time_entry_widget", locals: { error: @time_entry.errors.full_messages.to_sentence }) }
      end
    end
  end

  def update
    authorize @time_entry, policy_class: TimeEntryPolicy

    respond_to do |format|
      if @time_entry.update(time_entry_params)
        format.html { redirect_to dashboard_path, notice: "Time entry updated." }
        format.turbo_stream
      else
        format.html { redirect_to dashboard_path, alert: @time_entry.errors.full_messages.to_sentence }
        format.turbo_stream
      end
    end
  end

  def stop
    authorize @time_entry, policy_class: TimeEntryPolicy

    respond_to do |format|
      if @time_entry.stop!(notes: params[:notes])
        format.html { redirect_to dashboard_path, notice: "Time tracking stopped." }
        format.turbo_stream
      else
        format.html { redirect_to dashboard_path, alert: "Failed to stop time tracking." }
        format.turbo_stream
      end
    end
  end

  private

  def set_time_entry
    @time_entry = TaskTimeEntry.find(params[:id])
  end

  def time_entry_params
    params.require(:time_entry).permit(:task_id, :notes)
  end
end
