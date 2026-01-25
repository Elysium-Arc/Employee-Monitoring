# frozen_string_literal: true

FactoryBot.define do
  factory :work_break do
    work_session
    started_at { Time.current }
    ended_at { nil }

    trait :active do
      ended_at { nil }
    end

    trait :completed do
      ended_at { Time.current + 15.minutes }
    end
  end
end
