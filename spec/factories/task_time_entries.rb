# frozen_string_literal: true

FactoryBot.define do
  factory :task_time_entry do
    task
    user
    started_at { Time.current }
    ended_at { nil }

    trait :completed do
      ended_at { Time.current + 2.hours }
    end

    trait :active do
      ended_at { nil }
    end

    trait :without_task do
      task { nil }
      notes { "General work - #{Faker::Lorem.sentence}" }
    end

    trait :general_entry do
      task { nil }
      notes { "Working on #{Faker::Company.catch_phrase}" }
    end
  end
end
