# frozen_string_literal: true

class DailyReportJob < ApplicationJob
  queue_as :reports

  def perform(date = Date.yesterday)
    Rails.logger.info "Generating daily reports for #{date}"

    # Generate individual user reports
    User.active.find_each do |user|
      generate_user_report(user, date)
    end

    # Generate department reports
    Department.find_each do |department|
      generate_department_report(department, date)
    end

    Rails.logger.info "Daily reports generation completed for #{date}"
  end

  private

  def generate_user_report(user, date)
    sessions = user.work_sessions.where(
      started_at: date.all_day
    )

    report_data = {
      user_id: user.id,
      date: date,
      total_sessions: sessions.count,
      total_active_seconds: sessions.sum(:total_active_seconds),
      total_idle_seconds: sessions.sum(:total_idle_seconds),
      total_screenshots: user.screenshots.where(captured_at: date.all_day).count,
      tasks_completed: user.tasks.where(updated_at: date.all_day, status: :completed).count,
      first_session_start: sessions.minimum(:started_at),
      last_session_end: sessions.maximum(:ended_at)
    }

    # Calculate work hours
    report_data[:total_hours] = (report_data[:total_active_seconds] / 3600.0).round(2)

    # Store or log the report
    Rails.logger.info "User #{user.id} report: #{report_data.to_json}"

    report_data
  end

  def generate_department_report(department, date)
    users = department.users.active

    report_data = {
      department_id: department.id,
      department_name: department.name,
      date: date,
      employee_count: users.count,
      employees_worked: 0,
      total_hours: 0,
      total_screenshots: 0,
      tasks_completed: 0
    }

    users.find_each do |user|
      user_sessions = user.work_sessions.where(started_at: date.all_day)

      if user_sessions.any?
        report_data[:employees_worked] += 1
        report_data[:total_hours] += user_sessions.sum(:total_active_seconds) / 3600.0
        report_data[:total_screenshots] += user.screenshots.where(captured_at: date.all_day).count
        report_data[:tasks_completed] += user.tasks.where(updated_at: date.all_day, status: :completed).count
      end
    end

    report_data[:total_hours] = report_data[:total_hours].round(2)
    report_data[:avg_hours_per_employee] = (
      report_data[:employees_worked] > 0 ?
        (report_data[:total_hours] / report_data[:employees_worked]).round(2) : 0
    )

    Rails.logger.info "Department #{department.id} report: #{report_data.to_json}"

    report_data
  end
end
