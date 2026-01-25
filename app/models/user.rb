class User < ApplicationRecord
  # Include default devise modules. Others available are:
  # :confirmable, :lockable, :timeoutable and :omniauthable
  devise :database_authenticatable, :registerable,
         :recoverable, :rememberable, :validatable, :trackable

  # Associations
  belongs_to :department, optional: true, counter_cache: true
  has_many :work_sessions, dependent: :destroy
  has_many :screenshots, dependent: :destroy
  has_many :tasks, dependent: :nullify
  has_many :task_time_entries, dependent: :destroy
  has_many :activity_logs, dependent: :destroy
  has_many :agent_tokens, dependent: :destroy
  has_one :managed_department, class_name: "Department", foreign_key: :manager_id, dependent: :nullify, inverse_of: :manager
  has_one_attached :avatar

  # Notifications
  has_many :notifications, foreign_key: :recipient_id, dependent: :destroy
  has_one :notification_preference, dependent: :destroy

  # Time Adjustments
  has_many :time_adjustments, dependent: :destroy
  has_many :reviewed_adjustments, class_name: "TimeAdjustment", foreign_key: :reviewer_id, dependent: :nullify

  # Enums
  enum :role, { employee: 0, manager: 1, admin: 2 }

  # Validations
  validates :first_name, presence: true, length: { maximum: 50 }
  validates :last_name, presence: true, length: { maximum: 50 }
  validates :role, presence: true

  # Scopes
  scope :active, -> { where(active: true) }
  scope :inactive, -> { where(active: false) }
  scope :employees, -> { where(role: :employee) }
  scope :managers, -> { where(role: :manager) }
  scope :admins, -> { where(role: :admin) }
  scope :in_department, ->(department_id) { where(department_id: department_id) }
  scope :currently_working, -> { joins(:work_sessions).merge(WorkSession.active) }

  # Ransack configuration
  def self.ransackable_attributes(auth_object = nil)
    %w[first_name last_name email role department_id active created_at]
  end

  def self.ransackable_associations(auth_object = nil)
    %w[department]
  end

  # Instance methods
  def full_name
    "#{first_name} #{last_name}".strip
  end

  def current_session
    work_sessions.active.order(started_at: :desc).first
  end
  alias_method :current_work_session, :current_session

  # Returns the ongoing session (active or paused) - for API operations
  def ongoing_session
    work_sessions.where(status: [ :active, :paused ]).order(started_at: :desc).first
  end

  def working?
    ongoing_session.present?
  end

  def today_worked_hours
    today_sessions = work_sessions.today.completed
    total_seconds = today_sessions.sum(:total_active_seconds)

    # Add current session time if currently working
    if working? && ongoing_session.started_at.to_date == Date.current
      total_seconds += ongoing_session.duration
    end

    (total_seconds / 3600.0).round(2)
  end

  def this_week_worked_hours
    week_sessions = work_sessions.this_week.completed
    total_seconds = week_sessions.sum(:total_active_seconds)

    # Add current session time if currently working
    if working?
      total_seconds += ongoing_session.duration
    end

    (total_seconds / 3600.0).round(2)
  end

  def generate_agent_token!(device_name: nil)
    token = SecureRandom.hex(32)
    agent_tokens.create!(
      token_digest: Digest::SHA256.hexdigest(token),
      device_name: device_name
    )
    token
  end

  def can_manage?(user)
    return true if admin?
    return false unless manager?

    # Managers can manage employees in their department
    department_id.present? && user.department_id == department_id
  end

  def team_members
    return User.none unless manager? || admin?
    return User.active if admin?

    User.active.in_department(department_id)
  end

  def active_tasks
    tasks.where(status: [ :pending, :in_progress ])
  end

  def tracking_task
    task_time_entries.where(ended_at: nil).first&.task
  end

  def current_time_entry
    task_time_entries.active.first
  end

  def tracking_time?
    current_time_entry.present?
  end

  # Notification helpers
  def unread_notifications_count
    notifications.unread.count
  end

  def recent_notifications(limit = 10)
    notifications.recent.limit(limit)
  end

  def notification_preferences
    notification_preference || build_notification_preference
  end

  # Returns pending time adjustment requests for this user's team (for managers)
  def pending_team_adjustments
    return TimeAdjustment.none unless manager? || admin?

    if admin?
      TimeAdjustment.pending_review
    else
      TimeAdjustment.pending_review.for_department(department)
    end
  end

  # Caching methods for performance optimization
  def cached_today_hours
    Rails.cache.fetch(today_hours_cache_key, expires_in: 5.minutes) do
      today_worked_hours
    end
  end

  def cached_week_hours
    Rails.cache.fetch(week_hours_cache_key, expires_in: 5.minutes) do
      this_week_worked_hours
    end
  end

  def invalidate_hours_cache!
    Rails.cache.delete(today_hours_cache_key)
    Rails.cache.delete(week_hours_cache_key)
  end

  private

  def today_hours_cache_key
    "user/#{id}/today_hours/#{Date.current}"
  end

  def week_hours_cache_key
    "user/#{id}/week_hours/#{Date.current.beginning_of_week}"
  end
end
