class Task < ApplicationRecord
  # Associations
  belongs_to :user, optional: true, counter_cache: true
  belongs_to :project, optional: true, counter_cache: true
  has_many :task_time_entries, dependent: :destroy

  # Enums
  enum :status, { pending: 0, in_progress: 1, completed: 2, blocked: 3 }
  enum :priority, { low: 0, medium: 1, high: 2, urgent: 3 }

  # Validations
  validates :title, presence: true, length: { maximum: 200 }
  validates :description, length: { maximum: 5000 }
  validates :status, presence: true
  validates :priority, presence: true
  validates :estimated_hours, numericality: { greater_than_or_equal_to: 0 }, allow_nil: true

  # Scopes
  scope :ordered, -> { order(priority: :desc, due_date: :asc) }
  scope :by_due_date, -> { order(due_date: :asc) }
  scope :by_priority, -> { order(priority: :desc) }
  scope :overdue, -> { where.not(status: :completed).where("due_date < ?", Date.current) }
  scope :due_today, -> { where(due_date: Date.current) }
  scope :due_soon, ->(days = 7) { where(due_date: Date.current..(Date.current + days.days)) }
  scope :unassigned, -> { where(user_id: nil) }
  scope :assigned_to, ->(user_id) { where(user_id: user_id) }
  scope :for_project, ->(project_id) { where(project_id: project_id) }
  scope :active, -> { where(status: [ :pending, :in_progress ]) }

  # Instance methods
  def total_time_spent
    task_time_entries.sum(:duration_seconds)
  end

  def total_time_spent_hours
    (total_time_spent / 3600.0).round(2)
  end

  def progress_percentage
    return 0 unless estimated_hours && estimated_hours > 0

    actual_hours = total_time_spent_hours
    percentage = ((actual_hours / estimated_hours) * 100).round
    [ percentage, 100 ].min
  end

  def currently_tracking?
    task_time_entries.where(ended_at: nil).exists?
  end

  def current_time_entry
    task_time_entries.where(ended_at: nil).first
  end

  def start_tracking!(work_session = nil)
    return false if currently_tracking?

    user_for_tracking = work_session&.user || user
    return false unless user_for_tracking

    entry = task_time_entries.create!(
      user: user_for_tracking,
      work_session: work_session,
      started_at: Time.current
    )

    update!(status: :in_progress) if pending?

    # Log activity if work session exists
    if work_session
      work_session.activity_logs.create!(
        user: user_for_tracking,
        activity_type: :task_start,
        metadata: { task_id: id, task_title: title }
      )
    end

    entry
  end

  def stop_tracking!
    entry = current_time_entry
    return false unless entry

    entry.stop!

    # Log activity if work session exists
    if entry.work_session
      entry.work_session.activity_logs.create!(
        user: entry.user,
        activity_type: :task_stop,
        metadata: { task_id: id, task_title: title, duration_seconds: entry.duration_seconds }
      )
    end

    entry
  end

  def complete!
    return false if completed?

    stop_tracking! if currently_tracking?
    update!(status: :completed)
    true
  end

  def block!(reason: nil)
    stop_tracking! if currently_tracking?
    update!(status: :blocked, description: [ description, "Blocked: #{reason}" ].compact.join("\n\n"))
    true
  end

  def unblock!
    return false unless blocked?

    update!(status: :pending)
    true
  end

  def overdue?
    due_date.present? && due_date < Date.current && !completed?
  end

  def days_until_due
    return nil unless due_date

    (due_date - Date.current).to_i
  end

  def assign_to!(new_user)
    update!(user: new_user)
  end

  def unassign!
    update!(user: nil)
  end
end
