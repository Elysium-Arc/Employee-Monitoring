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
    @team_members = current_user.team_members.includes(:department).order(:first_name)
    @working_now = @team_members.currently_working.distinct
    @offline_count = @team_members.count - @working_now.count

    # Team stats
    @team_today_hours = @team_members.sum { |m| m.today_worked_hours }
    @team_screenshots_today = Screenshot.where(user: @team_members).today.count

    # Recent team activity
    @team_sessions = WorkSession.where(user: @team_members).active.includes(:user).recent.limit(10)
    @recent_team_screenshots = Screenshot.where(user: @team_members).recent.includes(:user).limit(12)

    # Tasks overview
    @team_tasks = Task.where(user: @team_members)
    @pending_tasks_count = @team_tasks.pending.count
    @in_progress_tasks_count = @team_tasks.in_progress.count
    @overdue_tasks_count = @team_tasks.overdue.count
  end

  def load_admin_data
    @total_users = User.active.count
    @working_now_count = User.active.currently_working.distinct.count
    @departments = Department.includes(:manager).ordered

    # Company-wide stats
    @today_hours = User.active.sum { |u| u.today_worked_hours }
    @screenshots_today = Screenshot.today.count
    @active_sessions = WorkSession.active.count

    # Recent activity across all users
    @recent_sessions = WorkSession.includes(:user).recent.limit(10)
    @recent_activity = ActivityLog.includes(:user).recent.limit(20)

    # Department breakdown
    @department_stats = @departments.map do |dept|
      {
        department: dept,
        employee_count: dept.employee_count,
        working_count: dept.currently_working_count,
        today_hours: dept.today_total_hours
      }
    end
  end
end
