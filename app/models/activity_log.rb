class ActivityLog < ApplicationRecord
  # Associations
  belongs_to :user
  belongs_to :work_session, optional: true

  # Enums
  enum :activity_type, {
    session_start: 0,
    session_end: 1,
    break_start: 2,
    break_end: 3,
    app_switch: 4,
    idle_start: 5,
    idle_end: 6,
    task_start: 7,
    task_stop: 8,
    heartbeat: 9,
    screenshot: 10
  }

  # Validations
  validates :activity_type, presence: true

  # Scopes
  scope :today, -> { where(created_at: Date.current.all_day) }
  scope :this_week, -> { where(created_at: Date.current.all_week) }
  scope :this_month, -> { where(created_at: Date.current.all_month) }
  scope :between_dates, ->(start_date, end_date) { where(created_at: start_date.beginning_of_day..end_date.end_of_day) }
  scope :recent, -> { order(created_at: :desc) }
  scope :for_user, ->(user_id) { where(user_id: user_id) }
  scope :for_session, ->(session_id) { where(work_session_id: session_id) }
  scope :session_events, -> { where(activity_type: [ :session_start, :session_end ]) }
  scope :break_events, -> { where(activity_type: [ :break_start, :break_end ]) }
  scope :task_events, -> { where(activity_type: [ :task_start, :task_stop ]) }
  scope :app_events, -> { where(activity_type: :app_switch) }

  # Class methods
  def self.log(user:, activity_type:, work_session: nil, metadata: {})
    create!(
      user: user,
      work_session: work_session,
      activity_type: activity_type,
      metadata: metadata
    )
  end

  # Instance methods
  def description
    case activity_type.to_sym
    when :session_start
      "Started work session"
    when :session_end
      duration = metadata["session_duration"]
      "Ended work session#{duration ? " (#{format_duration(duration)})" : ""}"
    when :break_start
      "Started break"
    when :break_end
      "Ended break"
    when :app_switch
      app_name = metadata["app_name"]
      "Switched to #{app_name || 'another app'}"
    when :idle_start
      "Became idle"
    when :idle_end
      "Resumed activity"
    when :task_start
      task_title = metadata["task_title"]
      "Started tracking: #{task_title || 'task'}"
    when :task_stop
      task_title = metadata["task_title"]
      "Stopped tracking: #{task_title || 'task'}"
    else
      activity_type.humanize
    end
  end

  def icon
    case activity_type.to_sym
    when :session_start then "play"
    when :session_end then "stop"
    when :break_start then "pause"
    when :break_end then "play"
    when :app_switch then "arrow-right"
    when :idle_start then "clock"
    when :idle_end then "activity"
    when :task_start then "check-circle"
    when :task_stop then "x-circle"
    else "circle"
    end
  end

  private

  def format_duration(seconds)
    hours = seconds / 3600
    minutes = (seconds % 3600) / 60
    format("%02d:%02d", hours, minutes)
  end
end
