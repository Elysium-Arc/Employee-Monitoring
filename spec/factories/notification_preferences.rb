# frozen_string_literal: true

FactoryBot.define do
  factory :notification_preference do
    user

    # In-app toggles (defaults)
    in_app_long_idle { true }
    in_app_missed_shift { true }
    in_app_extended_break { true }
    in_app_session_auto_ended { true }
    in_app_adjustment_requested { true }
    in_app_adjustment_resolved { true }

    # Email toggles (mostly disabled by default)
    email_long_idle { false }
    email_missed_shift { true }
    email_extended_break { false }
    email_session_auto_ended { true }
    email_adjustment_requested { true }
    email_adjustment_resolved { true }

    # Thresholds
    idle_threshold_minutes { 30 }
    break_threshold_minutes { 60 }

    # Quiet hours (nil by default)
    quiet_hours_start { nil }
    quiet_hours_end { nil }

    trait :all_disabled do
      in_app_long_idle { false }
      in_app_missed_shift { false }
      in_app_extended_break { false }
      in_app_session_auto_ended { false }
      in_app_adjustment_requested { false }
      in_app_adjustment_resolved { false }
      email_long_idle { false }
      email_missed_shift { false }
      email_extended_break { false }
      email_session_auto_ended { false }
      email_adjustment_requested { false }
      email_adjustment_resolved { false }
    end

    trait :with_quiet_hours do
      quiet_hours_start { "22:00" }
      quiet_hours_end { "06:00" }
    end

    trait :high_thresholds do
      idle_threshold_minutes { 60 }
      break_threshold_minutes { 120 }
    end
  end
end
