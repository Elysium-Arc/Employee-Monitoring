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

  # Instance methods
  def employee_count
    users.active.count
  end

  def active_employees
    users.active.employees
  end

  def currently_working_count
    users.active.currently_working.distinct.count
  end

  def today_total_hours
    users.active.sum { |user| user.today_worked_hours }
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
