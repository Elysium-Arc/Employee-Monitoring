# frozen_string_literal: true

class ReportsController < ApplicationController
  before_action :require_manager_or_admin!

  def index
    @start_date = params[:start_date].present? ? Date.parse(params[:start_date]) : Date.current.beginning_of_week
    @end_date = params[:end_date].present? ? Date.parse(params[:end_date]) : Date.current

    @users = policy_scope(User).active.includes(:department)
    @user_reports = generate_user_reports(@users, @start_date, @end_date)
  end

  def daily
    @date = params[:date].present? ? Date.parse(params[:date]) : Date.current
    @sessions = policy_scope(WorkSession).includes(:user)
                                         .where(started_at: @date.all_day)
                                         .order(started_at: :desc)
    @total_hours = (@sessions.sum(&:duration) / 3600.0).round(1)
    @active_employees = @sessions.map(&:user_id).uniq.count
    @screenshots = Screenshot.where(captured_at: @date.all_day)
    @screenshot_count = @screenshots.count
  end

  def weekly
    @week_start = params[:week].present? ? Date.parse(params[:week]) : Date.current.beginning_of_week
    @week_end = @week_start.end_of_week

    @sessions = policy_scope(WorkSession).includes(:user)
                                         .where(started_at: @week_start.beginning_of_day..@week_end.end_of_day)
                                         .order(started_at: :desc)
    @total_hours = (@sessions.sum(&:duration) / 3600.0).round(1)
    @active_employees = @sessions.map(&:user_id).uniq.count

    # Daily breakdown for the week
    @daily_stats = {}
    (@week_start..@week_end).each do |date|
      day_sessions = @sessions.select { |s| s.started_at.to_date == date }
      @daily_stats[date] = {
        sessions: day_sessions.count,
        hours: (day_sessions.sum(&:duration) / 3600.0).round(1),
        employees: day_sessions.map(&:user_id).uniq.count
      }
    end
  end

  def employee
    @users = policy_scope(User).active.includes(:department).order(:first_name)
  end

  def department
    @departments = policy_scope(Department).includes(:manager, :projects).with_today_stats.ordered
  end

  def export
    @start_date = params[:start_date].present? ? Date.parse(params[:start_date]) : Date.current.beginning_of_week
    @end_date = params[:end_date].present? ? Date.parse(params[:end_date]) : Date.current

    @users = policy_scope(User).active.includes(:department)
    @user_reports = generate_user_reports(@users, @start_date, @end_date)

    respond_to do |format|
      format.csv do
        headers["Content-Disposition"] = "attachment; filename=report_#{@start_date}_to_#{@end_date}.csv"
        headers["Content-Type"] = "text/csv"
      end
    end
  end

  def timeline
    @date = params[:date].present? ? Date.parse(params[:date]) : Date.current
    @view_type = params[:view] || "day"

    @time_entries = policy_scope(TaskTimeEntry, policy_scope_class: TimeEntryPolicy::Scope).includes(:task, :user)

    case @view_type
    when "week"
      @week_start = @date.beginning_of_week
      @week_end = @date.end_of_week
      @time_entries = @time_entries.between_dates(@week_start, @week_end)
      @grouped_entries = @time_entries.group_by { |e| e.started_at.to_date }
    else
      @time_entries = @time_entries.by_date(@date)
      @grouped_entries = { @date => @time_entries.to_a }
    end

    @time_entries = @time_entries.recent

    # Stats
    @total_duration = @time_entries.completed.sum(:duration_seconds)
    @entries_count = @time_entries.count
    @task_entries_count = @time_entries.with_task.count
    @general_entries_count = @time_entries.without_task.count
    @active_users = @time_entries.select(:user_id).distinct.count
  end

  private

  # Optimized version using database aggregation instead of N+1 queries
  def generate_user_reports(users, start_date, end_date)
    user_ids = users.pluck(:id)
    date_range = start_date.beginning_of_day..end_date.end_of_day

    # Aggregate all session stats in one query
    session_stats = WorkSession.where(user_id: user_ids, started_at: date_range)
                               .group(:user_id)
                               .select(
                                 :user_id,
                                 "SUM(total_active_seconds) as total_active",
                                 "SUM(total_idle_seconds) as total_idle",
                                 "COUNT(*) as session_count"
                               ).index_by(&:user_id)

    # Get screenshot counts in one query
    screenshot_counts = Screenshot.where(user_id: user_ids)
                                  .between_dates(start_date, end_date)
                                  .group(:user_id)
                                  .count

    # Get completed task counts in one query
    task_counts = Task.where(user_id: user_ids, status: :completed)
                      .where(updated_at: date_range)
                      .group(:user_id)
                      .count

    users.map do |user|
      stats = session_stats[user.id]
      {
        user: user,
        total_hours: (stats&.total_active.to_i / 3600.0).round(2),
        idle_hours: (stats&.total_idle.to_i / 3600.0).round(2),
        sessions: stats&.session_count.to_i,
        screenshots: screenshot_counts[user.id] || 0,
        tasks_completed: task_counts[user.id] || 0
      }
    end.sort_by { |r| -r[:total_hours] }
  end

  def calculate_total_hours(users, start_date, end_date)
    user_ids = users.pluck(:id)
    date_range = start_date.beginning_of_day..end_date.end_of_day

    WorkSession.where(user_id: user_ids, started_at: date_range)
               .sum(:total_active_seconds) / 3600.0
  end
end
