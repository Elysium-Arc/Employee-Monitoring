class Project < ApplicationRecord
  # Associations
  belongs_to :department, optional: true, counter_cache: true
  has_many :tasks, dependent: :destroy

  # Enums
  enum :status, { active: 0, completed: 1, archived: 2 }

  # Validations
  validates :name, presence: true, length: { maximum: 200 }
  validates :description, length: { maximum: 2000 }
  validates :status, presence: true

  # Scopes
  scope :ordered, -> { order(:name) }
  scope :by_deadline, -> { order(deadline: :asc) }
  scope :overdue, -> { active.where("deadline < ?", Date.current) }
  scope :due_soon, ->(days = 7) { active.where(deadline: Date.current..(Date.current + days.days)) }
  scope :for_department, ->(department_id) { where(department_id: department_id) }

  # Instance methods
  def task_count
    tasks.count
  end

  def completed_task_count
    tasks.completed.count
  end

  def pending_task_count
    tasks.pending.count
  end

  def in_progress_task_count
    tasks.in_progress.count
  end

  def progress_percentage
    return 0 if task_count.zero?

    ((completed_task_count.to_f / task_count) * 100).round
  end

  def overdue?
    deadline.present? && deadline < Date.current && active?
  end

  def days_until_deadline
    return nil unless deadline

    (deadline - Date.current).to_i
  end

  def total_time_spent_seconds
    tasks.sum { |task| task.total_time_spent }
  end

  def total_time_spent
    seconds = total_time_spent_seconds
    hours = seconds / 3600
    minutes = (seconds % 3600) / 60
    "#{hours}h #{minutes}m"
  end

  def total_estimated_hours
    tasks.sum(:estimated_hours).to_f
  end

  def complete!
    return false if completed? || archived?

    update!(status: :completed)
    true
  end

  def archive!
    update!(status: :archived)
    true
  end

  def reopen!
    return false unless completed? || archived?

    update!(status: :active)
    true
  end
end
