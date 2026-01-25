# frozen_string_literal: true

FactoryBot.define do
  factory :work_break do
    work_session
    sequence(:started_at) { |n| Time.current - (n * 30).minutes }
    ended_at { |wb| wb.started_at ? wb.started_at + 15.minutes : nil }

    trait :active do
      started_at { Time.current }
      ended_at { nil }
    end

    trait :completed do
      ended_at { |wb| wb.started_at + 15.minutes }
    end
  end
end
