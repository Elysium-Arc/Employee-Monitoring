class Department < ApplicationRecord
  # Associations
  belongs_to :manager, class_name: "User", optional: true, inverse_of: :managed_department
  has_many :users, dependent: :nullify
  has_many :projects, dependent: :destroy

  # Validations
  validates :name, presence: true, uniqueness: true, length: { maximum: 100 }
  validates :description, length: { maximum: 500 }

  # Scopes
  scope :with_manager, -> { where.not(manager_id: nil) }
  scope :without_manager, -> { where(manager_id: nil) }
  scope :ordered, -> { order(:name) }

  # Scope with preloaded stats for dashboard optimization
  scope :with_today_stats, -> {
    select(
      "departments.*",
      "(SELECT COUNT(*) FROM users WHERE users.department_id = departments.id AND users.active = true) AS cached_employee_count",
      "(SELECT COUNT(DISTINCT work_sessions.user_id) FROM work_sessions
        INNER JOIN users ON users.id = work_sessions.user_id
        WHERE users.department_id = departments.id
        AND work_sessions.status IN (0, 1)
        AND work_sessions.started_at >= '#{Date.current.beginning_of_day}'
       ) AS cached_working_count",
      "(SELECT COALESCE(SUM(work_sessions.total_active_seconds), 0) FROM work_sessions
        INNER JOIN users ON users.id = work_sessions.user_id
        WHERE users.department_id = departments.id
        AND users.active = true
        AND work_sessions.started_at >= '#{Date.current.beginning_of_day}'
        AND work_sessions.started_at < '#{Date.current.end_of_day}'
       ) AS cached_today_seconds"
    )
  }

  # Instance methods
  def employee_count
    # Use counter cache if available, otherwise query
    if has_attribute?(:cached_employee_count)
      cached_employee_count.to_i
    else
      users_count > 0 ? users_count : users.active.count
    end
  end

  def active_employees
    users.active.employees
  end

  def currently_working_count
    if has_attribute?(:cached_working_count)
      cached_working_count.to_i
    else
      users.active.currently_working.distinct.count
    end
  end

  def today_total_hours
    if has_attribute?(:cached_today_seconds)
      (cached_today_seconds.to_i / 3600.0).round(2)
    else
      calculate_today_total_hours
    end
  end

  def calculate_today_total_hours
    WorkSession.joins(:user)
               .where(users: { department_id: id, active: true })
               .where(started_at: Date.current.all_day)
               .sum(:total_active_seconds) / 3600.0
  end

  def active_projects
    projects.active
  end

  # Shift timing helpers
  def shift_start_time_today
    return nil unless expected_shift_start
    Time.current.change(hour: expected_shift_start.hour, min: expected_shift_start.min)
  end

  def shift_deadline_time_today
    return nil unless shift_start_time_today
    shift_start_time_today + (shift_grace_period_minutes || 30).minutes
  end

  # Returns employees who haven't started their shift after the grace period
  def employees_missing_shift
    return User.none unless shift_deadline_time_today && Time.current > shift_deadline_time_today

    active_employees.where.not(
      id: WorkSession.today.select(:user_id)
    )
  end
end
