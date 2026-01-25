# frozen_string_literal: true

module ChartsHelper
  # Default color palette for charts
  CHART_COLORS = {
    primary: "rgba(99, 102, 241, 0.7)",      # Indigo
    primary_border: "rgb(99, 102, 241)",
    success: "rgba(34, 197, 94, 0.7)",       # Green
    success_border: "rgb(34, 197, 94)",
    warning: "rgba(249, 115, 22, 0.7)",      # Orange
    warning_border: "rgb(249, 115, 22)",
    danger: "rgba(239, 68, 68, 0.7)",        # Red
    danger_border: "rgb(239, 68, 68)",
    purple: "rgba(139, 92, 246, 0.7)",       # Purple
    purple_border: "rgb(139, 92, 246)",
    pink: "rgba(236, 72, 153, 0.7)",         # Pink
    pink_border: "rgb(236, 72, 153)",
    cyan: "rgba(6, 182, 212, 0.7)",          # Cyan
    cyan_border: "rgb(6, 182, 212)",
    amber: "rgba(245, 158, 11, 0.7)",        # Amber
    amber_border: "rgb(245, 158, 11)"
  }.freeze

  MULTI_COLORS = [
    CHART_COLORS[:primary],
    CHART_COLORS[:success],
    CHART_COLORS[:warning],
    CHART_COLORS[:purple],
    CHART_COLORS[:pink],
    CHART_COLORS[:cyan],
    CHART_COLORS[:amber],
    CHART_COLORS[:danger]
  ].freeze

  # Weekly hours bar chart data
  def weekly_chart_data(daily_stats)
    {
      labels: daily_stats.keys.map { |d| I18n.l(d, format: :short) rescue d.strftime("%a") },
      datasets: [ {
        label: I18n.t("views.reports.hours_worked"),
        data: daily_stats.values.map { |s| s[:hours] },
        backgroundColor: CHART_COLORS[:primary],
        borderColor: CHART_COLORS[:primary_border],
        borderWidth: 1,
        borderRadius: 4
      } ]
    }
  end

  # Employee hours horizontal bar chart
  def employee_hours_chart_data(user_reports, limit: 10)
    top_users = user_reports.first(limit)
    {
      labels: top_users.map { |r| r[:user].full_name },
      datasets: [ {
        label: I18n.t("views.reports.total_hours"),
        data: top_users.map { |r| r[:total_hours].round(1) },
        backgroundColor: CHART_COLORS[:primary],
        borderColor: CHART_COLORS[:primary_border],
        borderWidth: 1,
        borderRadius: 4
      } ]
    }
  end

  # Department comparison doughnut chart
  def department_chart_data(departments)
    {
      labels: departments.map(&:name),
      datasets: [ {
        label: I18n.t("views.reports.total_hours"),
        data: departments.map { |d| d.today_total_hours.round(1) },
        backgroundColor: MULTI_COLORS.first(departments.size),
        borderWidth: 2,
        borderColor: "#fff"
      } ]
    }
  end

  # Activity breakdown pie chart
  def activity_breakdown_chart_data(screenshots)
    counts = screenshots.group(:activity_level).count

    # Ensure we have all activity levels
    activity_levels = %w[active idle away]
    data = activity_levels.map { |level| counts[level] || 0 }
    labels = activity_levels.map { |level| I18n.t("enums.screenshot.activity_level.#{level}") }

    colors = [
      CHART_COLORS[:success], # active - green
      CHART_COLORS[:warning], # idle - orange
      CHART_COLORS[:danger]   # away - red
    ]

    {
      labels: labels,
      datasets: [ {
        data: data,
        backgroundColor: colors,
        borderWidth: 2,
        borderColor: "#fff"
      } ]
    }
  end

  # Sessions per day line chart
  def sessions_trend_chart_data(daily_stats)
    {
      labels: daily_stats.keys.map { |d| I18n.l(d, format: :short) rescue d.strftime("%a") },
      datasets: [ {
        label: I18n.t("views.reports.total_sessions"),
        data: daily_stats.values.map { |s| s[:sessions] },
        backgroundColor: CHART_COLORS[:success],
        borderColor: CHART_COLORS[:success_border],
        borderWidth: 2,
        fill: false,
        tension: 0.3
      } ]
    }
  end

  # Employee comparison multi-metric chart
  def employee_comparison_chart_data(user_reports, limit: 5)
    top_users = user_reports.first(limit)
    {
      labels: top_users.map { |r| r[:user].full_name },
      datasets: [
        {
          label: I18n.t("views.reports.total_hours"),
          data: top_users.map { |r| r[:total_hours].round(1) },
          backgroundColor: CHART_COLORS[:primary],
          borderColor: CHART_COLORS[:primary_border],
          borderWidth: 1
        },
        {
          label: I18n.t("views.reports.idle_hours"),
          data: top_users.map { |r| r[:idle_hours].round(1) },
          backgroundColor: CHART_COLORS[:warning],
          borderColor: CHART_COLORS[:warning_border],
          borderWidth: 1
        }
      ]
    }
  end

  # Task completion chart
  def task_status_chart_data(tasks)
    status_counts = tasks.group(:status).count

    labels = Task.statuses.keys.map { |s| I18n.t("enums.task.status.#{s}") }
    data = Task.statuses.keys.map { |s| status_counts[s] || 0 }

    colors = [
      CHART_COLORS[:warning],  # pending
      CHART_COLORS[:primary],  # in_progress
      CHART_COLORS[:success],  # completed
      CHART_COLORS[:danger]    # blocked
    ]

    {
      labels: labels,
      datasets: [ {
        data: data,
        backgroundColor: colors,
        borderWidth: 2,
        borderColor: "#fff"
      } ]
    }
  end

  # Time entries by day chart
  def time_entries_chart_data(grouped_entries)
    {
      labels: grouped_entries.keys.map { |d| I18n.l(d, format: :short) rescue d.strftime("%a") },
      datasets: [
        {
          label: I18n.t("views.reports.task_entries"),
          data: grouped_entries.values.map { |entries| entries.count { |e| e.task_id.present? } },
          backgroundColor: CHART_COLORS[:primary],
          borderColor: CHART_COLORS[:primary_border],
          borderWidth: 1,
          borderRadius: 4
        },
        {
          label: I18n.t("views.reports.general_entries"),
          data: grouped_entries.values.map { |entries| entries.count { |e| e.task_id.nil? } },
          backgroundColor: CHART_COLORS[:success],
          borderColor: CHART_COLORS[:success_border],
          borderWidth: 1,
          borderRadius: 4
        }
      ]
    }
  end

  # Department employee count bar chart
  def department_employees_chart_data(departments)
    {
      labels: departments.map(&:name),
      datasets: [ {
        label: I18n.t("views.departments.employee_count"),
        data: departments.map(&:employee_count),
        backgroundColor: MULTI_COLORS.first(departments.size),
        borderWidth: 1,
        borderRadius: 4
      } ]
    }
  end
end
