class Notification < ApplicationRecord
  # Associations
  belongs_to :recipient, class_name: "User"
  belongs_to :actor, class_name: "User", optional: true
  belongs_to :notifiable, polymorphic: true, optional: true

  # Enums
  enum :notification_type, {
    long_idle: 0,
    missed_shift: 1,
    extended_break: 2,
    session_auto_ended: 3,
    adjustment_requested: 4,
    adjustment_approved: 5,
    adjustment_rejected: 6
  }

  # Validations
  validates :notification_type, presence: true
  validates :title, presence: true, length: { maximum: 255 }
  validates :message, length: { maximum: 1000 }

  # Scopes
  scope :unread, -> { where(read_at: nil) }
  scope :read, -> { where.not(read_at: nil) }
  scope :recent, -> { order(created_at: :desc) }
  scope :for_recipient, ->(user) { where(recipient: user) }
  scope :today, -> { where(created_at: Time.current.beginning_of_day..) }
  scope :alerts, -> { where(notification_type: [ :long_idle, :missed_shift, :extended_break, :session_auto_ended ]) }
  scope :adjustment_related, -> { where(notification_type: [ :adjustment_requested, :adjustment_approved, :adjustment_rejected ]) }

  # Ransack configuration
  def self.ransackable_attributes(auth_object = nil)
    %w[notification_type read_at created_at recipient_id actor_id]
  end

  def self.ransackable_associations(auth_object = nil)
    %w[recipient actor]
  end

  def self.ransackable_scopes(auth_object = nil)
    %w[unread read alerts adjustment_related]
  end

  # Instance methods
  def read?
    read_at.present?
  end

  def unread?
    !read?
  end

  def mark_as_read!
    return if read?
    update!(read_at: Time.current)
  end

  def emailed?
    emailed_at.present?
  end

  def mark_as_emailed!
    return if emailed?
    update!(emailed_at: Time.current)
  end

  # Returns the URL path to navigate to when notification is clicked
  def action_path
    case notification_type
    when "long_idle", "missed_shift", "extended_break", "session_auto_ended"
      return nil unless notifiable.is_a?(WorkSession)
      "/work_sessions/#{notifiable.id}"
    when "adjustment_requested", "adjustment_approved", "adjustment_rejected"
      return nil unless notifiable.is_a?(TimeAdjustment)
      "/time_adjustments/#{notifiable.id}"
    else
      "/notifications"
    end
  end

  # Returns icon name based on notification type
  def icon
    case notification_type
    when "long_idle" then "clock"
    when "missed_shift" then "calendar-x"
    when "extended_break" then "coffee"
    when "session_auto_ended" then "log-out"
    when "adjustment_requested" then "edit"
    when "adjustment_approved" then "check-circle"
    when "adjustment_rejected" then "x-circle"
    else "bell"
    end
  end

  # Returns color class based on notification type
  def color_class
    case notification_type
    when "long_idle", "extended_break" then "text-yellow-600"
    when "missed_shift", "adjustment_rejected" then "text-red-600"
    when "session_auto_ended" then "text-gray-600"
    when "adjustment_approved" then "text-green-600"
    when "adjustment_requested" then "text-blue-600"
    else "text-gray-600"
    end
  end

  # Class methods for duplicate prevention
  def self.exists_recent?(recipient:, notification_type:, notifiable: nil, cooldown_hours: 1)
    scope = where(recipient: recipient, notification_type: notification_type)
    scope = scope.where(notifiable: notifiable) if notifiable
    scope.where("created_at > ?", cooldown_hours.hours.ago).exists?
  end
end
