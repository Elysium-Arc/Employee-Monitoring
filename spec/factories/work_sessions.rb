# frozen_string_literal: true

FactoryBot.define do
  factory :work_session do
    user
    started_at { Time.current }
    ended_at { nil }
    status { :active }
    total_active_seconds { 0 }
    total_idle_seconds { 0 }
    notes { nil }

    trait :active do
      status { :active }
      ended_at { nil }
    end

    trait :paused do
      status { :paused }
      ended_at { nil }
    end

    trait :completed do
      status { :completed }
      ended_at { Time.current + 8.hours }
      total_active_seconds { 7.hours.to_i }
      total_idle_seconds { 1.hour.to_i }
    end

    trait :with_screenshots do
      transient do
        screenshot_count_value { 5 }
      end

      after(:create) do |session, evaluator|
        create_list(:screenshot, evaluator.screenshot_count_value, work_session: session, user: session.user)
      end
    end
  end
end
