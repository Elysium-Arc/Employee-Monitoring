# frozen_string_literal: true

FactoryBot.define do
  factory :activity_log do
    user
    work_session { nil }
    activity_type { :app_switch }
    metadata { {} }

    trait :session_start do
      activity_type { :session_start }
    end

    trait :session_end do
      activity_type { :session_end }
      metadata { { session_duration: 3600 } }
    end

    trait :break_start do
      activity_type { :break_start }
    end

    trait :break_end do
      activity_type { :break_end }
    end

    trait :app_switch do
      activity_type { :app_switch }
      metadata { { app_name: "VS Code" } }
    end

    trait :idle_start do
      activity_type { :idle_start }
    end

    trait :idle_end do
      activity_type { :idle_end }
    end

    trait :heartbeat do
      activity_type { :heartbeat }
      metadata { { idle_seconds: 0 } }
    end
  end
end
