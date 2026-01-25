# frozen_string_literal: true

class ReportsController < ApplicationController
  include DateParsing

  before_action :require_manager_or_admin!

  def index
    @start_date = safe_parse_date(params[:start_date], Date.current.beginning_of_week)
    @end_date = safe_parse_date(params[:end_date], Date.current)

    @users = policy_scope(User).active.includes(:department)
    @user_reports = generate_user_reports(@users, @start_date, @end_date)
  end

  def daily
    @date = safe_parse_date(params[:date], Date.current)
    date_range = @date.all_day

    @sessions = policy_scope(WorkSession).includes(:user)
                                         .where(started_at: date_range)
                                         .order(started_at: :desc)

    # Use database aggregation instead of loading all records
    @total_hours = calculate_total_hours_for_range(date_range)
    @active_employees = @sessions.select(:user_id).distinct.count
    @screenshot_count = Screenshot.where(captured_at: date_range).count
  end

  def weekly
    @week_start = safe_parse_date(params[:week], Date.current.beginning_of_week)
    @week_end = @week_start.end_of_week
    date_range = @week_start.beginning_of_day..@week_end.end_of_day

    @sessions = policy_scope(WorkSession).includes(:user)
                                         .where(started_at: date_range)
                                         .order(started_at: :desc)

    # Use database aggregation instead of loading all records
    @total_hours = calculate_total_hours_for_range(date_range)
    @active_employees = @sessions.select(:user_id).distinct.count

    # Daily breakdown using database aggregation
    @daily_stats = calculate_daily_stats(@week_start, @week_end)
  end

  def employee
    @users = policy_scope(User).active.includes(:department).order(:first_name)
  end

  def department
    @departments = policy_scope(Department).includes(:manager, :projects).with_today_stats.ordered
  end

  def export
    @start_date = safe_parse_date(params[:start_date], Date.current.beginning_of_week)
    @end_date = safe_parse_date(params[:end_date], Date.current)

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
    @date = safe_parse_date(params[:date], Date.current)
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

  # Calculate total hours using database aggregation
  def calculate_total_hours_for_range(date_range)
    sessions = policy_scope(WorkSession).where(started_at: date_range)

    # Sum completed session time from total_active_seconds
    completed_seconds = sessions.where.not(status: :active).sum(:total_active_seconds)

    # For active sessions, calculate elapsed time
    active_sessions = sessions.where(status: :active)
    active_seconds = active_sessions.sum do |s|
      (Time.current - s.started_at).to_i
    end

    ((completed_seconds + active_seconds) / 3600.0).round(1)
  end

  # Calculate daily stats using database aggregation
  def calculate_daily_stats(week_start, week_end)
    date_range = week_start.beginning_of_day..week_end.end_of_day

    # Get aggregated stats grouped by date
    daily_data = policy_scope(WorkSession)
      .where(started_at: date_range)
      .group("DATE(started_at)")
      .select(
        "DATE(started_at) as session_date",
        "COUNT(*) as session_count",
        "SUM(total_active_seconds) as total_seconds",
        "COUNT(DISTINCT user_id) as unique_users"
      )
      .index_by { |r| r.session_date.to_date }

    # Build stats hash for each day
    stats = {}
    (week_start..week_end).each do |date|
      data = daily_data[date]
      stats[date] = {
        sessions: data&.session_count || 0,
        hours: ((data&.total_seconds || 0) / 3600.0).round(1),
        employees: data&.unique_users || 0
      }
    end
    stats
  end
end
