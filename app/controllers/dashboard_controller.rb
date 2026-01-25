# frozen_string_literal: true

class DashboardController < ApplicationController
  def index
    if current_user.admin?
      redirect_to admin_dashboard_path
    elsif current_user.manager?
      redirect_to manager_dashboard_path
    else
      employee_dashboard
    end
  end

  def manager
    authorize :dashboard, :manager?
    load_manager_data
    render :manager
  end

  def admin
    authorize :dashboard, :admin?
    load_admin_data
    render :admin
  end

  private

  def employee_dashboard
    @current_session = current_user.current_session
    @ongoing_session = current_user.ongoing_session
    @today_hours = current_user.today_worked_hours
    @week_hours = current_user.this_week_worked_hours
    @active_tasks = current_user.active_tasks.includes(:project).order(priority: :desc).limit(5)
    @tracking_task = current_user.tracking_task
    @recent_sessions = current_user.work_sessions.recent.limit(5)
    @recent_screenshots = current_user.screenshots.recent.limit(8)
    @today_screenshots_count = current_user.screenshots.today.count

    # Time entry tracking
    @current_time_entry = current_user.current_time_entry
    @today_time_entries = current_user.task_time_entries.today.completed.recent.limit(5)

    render :employee
  end

  def load_manager_data
    team_member_ids = current_user.team_members.pluck(:id)
    @team_members = current_user.team_members.includes(:department).order(:first_name)
    @working_now = @team_members.currently_working.distinct
    @offline_count = @team_members.count - @working_now.count

    # Team stats - optimized with database aggregation
    @team_today_hours = calculate_team_hours(team_member_ids)
    @team_screenshots_today = Screenshot.where(user_id: team_member_ids).today.count

    # Recent team activity
    @team_sessions = WorkSession.where(user_id: team_member_ids).active.includes(:user).recent.limit(10)
    @recent_team_screenshots = Screenshot.where(user_id: team_member_ids).recent.includes(:user).limit(12)

    # Tasks overview - single query with grouping
    task_stats = Task.where(user_id: team_member_ids)
                     .group(:status)
                     .count
    @pending_tasks_count = task_stats["pending"] || 0
    @in_progress_tasks_count = task_stats["in_progress"] || 0
    @overdue_tasks_count = Task.where(user_id: team_member_ids).overdue.count
  end

  def calculate_team_hours(user_ids)
    return 0.0 if user_ids.empty?

    # Sum completed sessions
    completed_seconds = WorkSession.where(user_id: user_ids)
                                   .today
                                   .completed
                                   .sum(:total_active_seconds)

    # Add ongoing session time
    ongoing_seconds = WorkSession.where(user_id: user_ids)
                                 .today
                                 .where(status: [ :active, :paused ])
                                 .sum("EXTRACT(EPOCH FROM (NOW() - started_at))::integer")

    ((completed_seconds + ongoing_seconds) / 3600.0).round(2)
  end

  def load_admin_data
    @total_users = User.active.count
    @working_now_count = WorkSession.where(status: [ :active, :paused ]).select(:user_id).distinct.count
    @departments = Department.includes(:manager).with_today_stats.ordered

    # Company-wide stats - optimized with database aggregation
    @today_hours = calculate_company_hours
    @screenshots_today = Screenshot.today.count
    @active_sessions = WorkSession.active.count

    # Recent activity across all users
    @recent_sessions = WorkSession.includes(:user).recent.limit(10)
    @recent_activity = ActivityLog.includes(:user).recent.limit(20)

    # Department breakdown - uses preloaded stats from with_today_stats scope
    @department_stats = @departments.map do |dept|
      {
        department: dept,
        employee_count: dept.employee_count,
        working_count: dept.currently_working_count,
        today_hours: dept.today_total_hours
      }
    end
  end

  def calculate_company_hours
    # Sum completed sessions for today
    completed_seconds = WorkSession.joins(:user)
                                   .where(users: { active: true })
                                   .today
                                   .completed
                                   .sum(:total_active_seconds)

    # Add ongoing session time
    ongoing_seconds = WorkSession.joins(:user)
                                 .where(users: { active: true })
                                 .today
                                 .where(status: [ :active, :paused ])
                                 .sum("EXTRACT(EPOCH FROM (NOW() - started_at))::integer")

    ((completed_seconds + ongoing_seconds) / 3600.0).round(2)
  end
end
