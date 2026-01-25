class NotificationPreference < ApplicationRecord
  # Associations
  belongs_to :user

  # Validations
  validates :user_id, uniqueness: true
  validates :idle_threshold_minutes, numericality: { greater_than: 0, less_than_or_equal_to: 480 }
  validates :break_threshold_minutes, numericality: { greater_than: 0, less_than_or_equal_to: 480 }

  # Check if a specific in-app notification type is enabled
  def in_app_enabled?(notification_type)
    case notification_type.to_s
    when "long_idle" then in_app_long_idle
    when "missed_shift" then in_app_missed_shift
    when "extended_break" then in_app_extended_break
    when "session_auto_ended" then in_app_session_auto_ended
    when "adjustment_requested" then in_app_adjustment_requested
    when "adjustment_approved", "adjustment_rejected" then in_app_adjustment_resolved
    else true
    end
  end

  # Check if a specific email notification type is enabled
  def email_enabled?(notification_type)
    case notification_type.to_s
    when "long_idle" then email_long_idle
    when "missed_shift" then email_missed_shift
    when "extended_break" then email_extended_break
    when "session_auto_ended" then email_session_auto_ended
    when "adjustment_requested" then email_adjustment_requested
    when "adjustment_approved", "adjustment_rejected" then email_adjustment_resolved
    else false
    end
  end

  # Check if currently in quiet hours
  def in_quiet_hours?
    return false if quiet_hours_start.blank? || quiet_hours_end.blank?

    current_time = Time.current.strftime("%H:%M")
    start_time = quiet_hours_start.strftime("%H:%M")
    end_time = quiet_hours_end.strftime("%H:%M")

    if start_time <= end_time
      # Normal range (e.g., 22:00 to 06:00 next day is NOT this case)
      current_time >= start_time && current_time <= end_time
    else
      # Overnight range (e.g., 22:00 to 06:00)
      current_time >= start_time || current_time <= end_time
    end
  end

  # Check if notifications should be sent (considering quiet hours)
  def should_notify?(notification_type, channel: :in_app)
    # Don't send during quiet hours
    return false if in_quiet_hours?

    case channel
    when :in_app then in_app_enabled?(notification_type)
    when :email then email_enabled?(notification_type)
    else false
    end
  end

  # Get or create preferences for a user
  def self.for_user(user)
    find_or_create_by(user: user)
  end
end
