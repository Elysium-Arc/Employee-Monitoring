class TaskTimeEntry < ApplicationRecord
  # Associations
  belongs_to :task, optional: true, counter_cache: true
  belongs_to :work_session, optional: true
  belongs_to :user

  # Validations
  validates :started_at, presence: true
  validates :duration_seconds, numericality: { greater_than_or_equal_to: 0 }
  validate :ended_at_after_started_at, if: :ended_at?
  validate :only_one_active_entry_per_user, on: :create
  validate :description_required_without_task

  # Callbacks
  before_validation :set_started_at, on: :create
  before_save :calculate_duration, if: :ended_at?

  # Scopes
  scope :active, -> { where(ended_at: nil) }
  scope :completed, -> { where.not(ended_at: nil) }
  scope :today, -> { where(started_at: Time.current.all_day) }
  scope :this_week, -> { where(started_at: Time.current.all_week) }
  scope :this_month, -> { where(started_at: Time.current.all_month) }
  scope :between_dates, ->(start_date, end_date) { where(started_at: start_date.beginning_of_day..end_date.end_of_day) }
  scope :recent, -> { order(started_at: :desc) }
  scope :for_user, ->(user_id) { where(user_id: user_id) }
  scope :for_task, ->(task_id) { where(task_id: task_id) }
  scope :with_task, -> { where.not(task_id: nil) }
  scope :without_task, -> { where(task_id: nil) }
  scope :by_date, ->(date) { where(started_at: date.to_time.all_day) }
  scope :by_week, ->(date) { where(started_at: date.to_time.all_week) }

  # Instance methods
  def active?
    ended_at.nil?
  end

  def duration
    return duration_seconds if ended_at.present?

    (Time.current - started_at).to_i
  end

  def duration_in_hours
    (duration / 3600.0).round(2)
  end

  def formatted_duration
    seconds = duration
    hours = seconds / 3600
    minutes = (seconds % 3600) / 60
    secs = seconds % 60
    format("%02d:%02d:%02d", hours, minutes, secs)
  end

  def stop!(notes: nil)
    return false unless active?

    update!(
      ended_at: Time.current,
      notes: notes
    )
    true
  end

  # Returns true if this is a general time entry (not linked to a task)
  def general_entry?
    task_id.nil?
  end

  # Returns a title for display purposes
  def display_title
    task&.title || notes.presence&.truncate(50) || "Untitled Time Entry"
  end

  # Alias for notes to provide semantic access
  def description
    notes
  end

  def description=(value)
    self.notes = value
  end

  # Class method to start a general time entry
  def self.start_general!(user:, work_session: nil, description: nil)
    create!(
      user: user,
      work_session: work_session,
      started_at: Time.current,
      notes: description
    )
  end

  private

  def set_started_at
    self.started_at ||= Time.current
  end

  def ended_at_after_started_at
    if ended_at < started_at
      errors.add(:ended_at, "must be after started_at")
    end
  end

  def calculate_duration
    self.duration_seconds = (ended_at - started_at).to_i
  end

  def only_one_active_entry_per_user
    if user && TaskTimeEntry.active.for_user(user_id).exists?
      errors.add(:base, "User already has an active time entry")
    end
  end

  def description_required_without_task
    if task_id.nil? && notes.blank?
      errors.add(:notes, "is required when no task is selected")
    end
  end
end
