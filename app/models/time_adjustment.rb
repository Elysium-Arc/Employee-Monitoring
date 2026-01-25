class TimeAdjustment < ApplicationRecord
  # Associations
  belongs_to :user
  belongs_to :reviewer, class_name: "User", optional: true
  belongs_to :adjustable, polymorphic: true, optional: true

  # Enums
  enum :adjustment_type, {
    add_missed_time: 0,
    modify_session_start: 1,
    modify_session_end: 2,
    modify_break_duration: 3,
    add_manual_entry: 4
  }

  enum :status, {
    pending: 0,
    approved: 1,
    rejected: 2
  }

  # Validations
  validates :adjustment_type, presence: true
  validates :status, presence: true
  validates :reason, presence: true, length: { minimum: 10, maximum: 1000 }
  validates :reviewer_notes, length: { maximum: 1000 }
  validate :requested_times_valid
  validate :cannot_review_own_request
  validate :adjustable_required_for_modifications
  validate :times_required_for_new_entries

  # Scopes
  scope :recent, -> { order(created_at: :desc) }
  scope :for_user, ->(user) { where(user: user) }
  scope :pending_review, -> { pending.order(created_at: :asc) }
  scope :reviewed, -> { where.not(status: :pending) }
  scope :today, -> { where(created_at: Time.current.beginning_of_day..) }
  scope :this_week, -> { where(created_at: Time.current.beginning_of_week..) }
  scope :for_department, ->(department) { joins(:user).where(users: { department_id: department.id }) }

  # Ransack configuration
  def self.ransackable_attributes(auth_object = nil)
    %w[adjustment_type status created_at requested_date user_id reviewer_id]
  end

  def self.ransackable_associations(auth_object = nil)
    %w[user reviewer]
  end

  # Callbacks
  before_save :capture_original_values, if: :will_save_change_to_status?

  # Instance methods
  def approve!(reviewer, notes: nil)
    return false unless pending?

    transaction do
      update!(
        status: :approved,
        reviewer: reviewer,
        reviewer_notes: notes,
        reviewed_at: Time.current
      )
      apply_adjustment!
    end
    true
  rescue ActiveRecord::RecordInvalid
    false
  end

  def reject!(reviewer, notes: nil)
    return false unless pending?

    update(
      status: :rejected,
      reviewer: reviewer,
      reviewer_notes: notes,
      reviewed_at: Time.current
    )
  end

  def duration_change
    return nil unless requested_duration_seconds && original_duration_seconds
    requested_duration_seconds - original_duration_seconds
  end

  def formatted_duration_change
    return nil unless duration_change
    sign = duration_change.positive? ? "+" : ""
    "#{sign}#{format_duration(duration_change.abs)}"
  end

  def human_adjustment_type
    case adjustment_type
    when "add_missed_time" then "Add Missed Time"
    when "modify_session_start" then "Modify Session Start"
    when "modify_session_end" then "Modify Session End"
    when "modify_break_duration" then "Modify Break Duration"
    when "add_manual_entry" then "Add Manual Entry"
    else adjustment_type.humanize
    end
  end

  def status_badge_class
    case status
    when "pending" then "bg-yellow-100 text-yellow-800"
    when "approved" then "bg-green-100 text-green-800"
    when "rejected" then "bg-red-100 text-red-800"
    else "bg-gray-100 text-gray-800"
    end
  end

  def reviewed?
    !pending?
  end

  private

  def requested_times_valid
    if requested_started_at.present? && requested_ended_at.present?
      if requested_ended_at <= requested_started_at
        errors.add(:requested_ended_at, "must be after the start time")
      end
    end

    if requested_date.present? && requested_date > Date.current
      errors.add(:requested_date, "cannot be in the future")
    end
  end

  def cannot_review_own_request
    if reviewer_id.present? && reviewer_id == user_id
      errors.add(:reviewer, "cannot review their own request")
    end
  end

  def adjustable_required_for_modifications
    return unless %w[modify_session_start modify_session_end modify_break_duration].include?(adjustment_type)

    if adjustable.blank?
      errors.add(:adjustable, "must be selected for modification requests")
    elsif %w[modify_session_start modify_session_end].include?(adjustment_type) && !adjustable.is_a?(WorkSession)
      errors.add(:adjustable, "must be a work session")
    elsif adjustment_type == "modify_break_duration" && !adjustable.is_a?(WorkBreak)
      errors.add(:adjustable, "must be a work break")
    end
  end

  def times_required_for_new_entries
    return unless %w[add_missed_time add_manual_entry].include?(adjustment_type)

    if requested_started_at.blank?
      errors.add(:requested_started_at, "is required for adding time entries")
    end

    if requested_ended_at.blank?
      errors.add(:requested_ended_at, "is required for adding time entries")
    end
  end

  def capture_original_values
    return unless adjustable.present? && status_was == "pending"

    case adjustable
    when WorkSession
      self.original_started_at ||= adjustable.started_at
      self.original_ended_at ||= adjustable.ended_at
      self.original_duration_seconds ||= adjustable.total_active_seconds
    when WorkBreak
      self.original_started_at ||= adjustable.started_at
      self.original_ended_at ||= adjustable.ended_at
      self.original_duration_seconds ||= adjustable.duration
    end
  end

  def apply_adjustment!
    return unless approved?

    case adjustment_type
    when "modify_session_start"
      return unless adjustable.is_a?(WorkSession) && requested_started_at
      adjustable.update!(started_at: requested_started_at)
    when "modify_session_end"
      return unless adjustable.is_a?(WorkSession) && requested_ended_at
      adjustable.update!(ended_at: requested_ended_at)
    when "modify_break_duration"
      return unless adjustable.is_a?(WorkBreak) && requested_ended_at
      adjustable.update!(ended_at: requested_ended_at)
    when "add_missed_time", "add_manual_entry"
      create_work_session_from_adjustment!
    end
  end

  def create_work_session_from_adjustment!
    return unless requested_started_at && requested_ended_at

    session = user.work_sessions.create!(
      started_at: requested_started_at,
      ended_at: requested_ended_at,
      status: :completed,
      total_active_seconds: (requested_ended_at - requested_started_at).to_i,
      total_idle_seconds: 0,
      notes: "Created from time adjustment ##{id}: #{reason.truncate(100)}"
    )

    # Link the created session back to this adjustment
    update_column(:adjustable_id, session.id)
    update_column(:adjustable_type, "WorkSession")
  end

  def format_duration(seconds)
    hours = seconds / 3600
    minutes = (seconds % 3600) / 60
    if hours > 0
      "#{hours}h #{minutes}m"
    else
      "#{minutes}m"
    end
  end
end
