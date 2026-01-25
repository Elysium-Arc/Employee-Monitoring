class WorkSession < ApplicationRecord
  # Associations
  belongs_to :user
  has_many :screenshots, dependent: :destroy
  has_many :task_time_entries, dependent: :destroy
  has_many :activity_logs, dependent: :destroy
  has_many :work_breaks, dependent: :destroy

  # Enums
  enum :status, { active: 0, paused: 1, completed: 2 }

  # Validations
  validates :started_at, presence: true
  validates :status, presence: true
  validates :total_active_seconds, numericality: { greater_than_or_equal_to: 0 }
  validates :total_idle_seconds, numericality: { greater_than_or_equal_to: 0 }
  validate :ended_at_after_started_at, if: :ended_at?

  # Callbacks
  before_validation :set_started_at, on: :create
  after_create :log_session_start
  after_save :invalidate_user_hours_cache
  after_destroy :invalidate_user_hours_cache

  # Scopes
  scope :today, -> { where(started_at: Time.current.all_day) }
  scope :this_week, -> { where(started_at: Time.current.all_week) }
  scope :this_month, -> { where(started_at: Time.current.all_month) }
  scope :between_dates, ->(start_date, end_date) { where(started_at: start_date.beginning_of_day..end_date.end_of_day) }
  scope :recent, -> { order(started_at: :desc) }
  scope :for_user, ->(user_id) { where(user_id: user_id) }

  # Ransack configuration
  def self.ransackable_attributes(auth_object = nil)
    %w[status started_at ended_at user_id created_at]
  end

  def self.ransackable_associations(auth_object = nil)
    %w[user]
  end

  # Instance methods
  def duration
    return 0 unless started_at

    end_time = ended_at || Time.current
    (end_time - started_at).to_i
  end

  # Working duration excludes all break time
  def working_duration
    return 0 unless started_at

    duration - total_break_seconds
  end

  # Returns the working seconds accumulated before the current break started
  # This is used by the timer to show the frozen time during a break
  def working_seconds_before_current_break
    return working_duration unless paused? && current_work_break

    # Time from start to when break started, minus all previous completed breaks
    time_until_break = (current_work_break.started_at - started_at).to_i
    completed_break_seconds = work_breaks.completed.sum(&:duration)
    time_until_break - completed_break_seconds
  end

  def duration_in_hours
    (working_duration / 3600.0).round(2)
  end

  def formatted_duration
    secs = working_duration
    hours = secs / 3600
    minutes = (secs % 3600) / 60
    seconds = secs % 60
    format("%02d:%02d:%02d", hours, minutes, seconds)
  end

  def complete!(notes: nil)
    return false unless active? || paused?

    # Stop any active task tracking
    task_time_entries.where(ended_at: nil).find_each(&:stop!)

    update!(
      status: :completed,
      ended_at: Time.current,
      total_active_seconds: calculate_active_seconds,
      notes: notes
    )

    log_activity(:session_end)
    true
  end

  def pause!
    return false unless active?

    transaction do
      work_breaks.create!(started_at: Time.current)
      update!(status: :paused)
      log_activity(:break_start)
    end
    true
  rescue ActiveRecord::RecordInvalid
    false
  end

  def resume!
    return false unless paused?

    transaction do
      current_work_break&.end!
      update!(status: :active)
      log_activity(:break_end)
    end
    true
  rescue ActiveRecord::RecordInvalid
    false
  end

  def current_work_break
    work_breaks.active.first
  end
  alias_method :current_break, :current_work_break

  def total_break_seconds
    work_breaks.sum do |b|
      b.duration
    end
  end

  def formatted_break_duration
    seconds = total_break_seconds
    hours = seconds / 3600
    minutes = (seconds % 3600) / 60
    secs = seconds % 60
    format("%02d:%02d:%02d", hours, minutes, secs)
  end

  def screenshot_count
    screenshots.count
  end

  def last_activity_at
    [
      screenshots.maximum(:captured_at),
      activity_logs.maximum(:created_at),
      started_at
    ].compact.max
  end

  def idle_time_since_last_activity
    return 0 unless active?

    (Time.current - last_activity_at).to_i
  end

  def stale?(threshold_hours: 12)
    return false unless active?

    last_activity_at < threshold_hours.hours.ago
  end

  private

  def set_started_at
    self.started_at ||= Time.current
  end

  def ended_at_after_started_at
    if ended_at && started_at && ended_at < started_at
      errors.add(:ended_at, "must be after started_at")
    end
  end

  def calculate_active_seconds
    return duration unless ended_at

    # For simplicity, total active time is duration minus idle time
    # In production, this would be calculated from activity logs
    duration - total_idle_seconds
  end

  def log_activity(activity_type)
    activity_logs.create!(
      user: user,
      activity_type: activity_type,
      metadata: { session_duration: duration }
    )
  end

  def log_session_start
    log_activity(:session_start)
  end

  def invalidate_user_hours_cache
    user&.invalidate_hours_cache!
  end
end
