# frozen_string_literal: true

FactoryBot.define do
  factory :time_adjustment do
    user
    reviewer { nil }
    adjustable { nil }
    adjustment_type { :add_missed_time }
    status { :pending }
    reason { "I forgot to clock in when I arrived at 9am. I was working on the project report." }
    reviewer_notes { nil }
    original_started_at { nil }
    original_ended_at { nil }
    original_duration_seconds { nil }
    requested_started_at { Time.current.beginning_of_day + 9.hours }
    requested_ended_at { Time.current.beginning_of_day + 17.hours }
    requested_duration_seconds { 8.hours.to_i }
    requested_date { Date.current }
    reviewed_at { nil }

    trait :add_missed_time do
      adjustment_type { :add_missed_time }
      reason { "Forgot to clock in when I arrived." }
    end

    trait :modify_session_start do
      adjustment_type { :modify_session_start }
      reason { "Started working earlier than recorded." }
      requested_ended_at { nil }
      association :adjustable, factory: [ :work_session, :completed ]
    end

    trait :modify_session_end do
      adjustment_type { :modify_session_end }
      reason { "Worked later than recorded." }
      requested_started_at { nil }
      association :adjustable, factory: [ :work_session, :completed ]
    end

    trait :modify_break_duration do
      adjustment_type { :modify_break_duration }
      reason { "Break was shorter than recorded." }
      association :adjustable, factory: [ :work_break, :completed ]
    end

    trait :add_manual_entry do
      adjustment_type { :add_manual_entry }
      reason { "Need to add time for off-site work." }
    end

    trait :pending do
      status { :pending }
      reviewer { nil }
      reviewed_at { nil }
    end

    trait :approved do
      status { :approved }
      reviewer { association :user, :manager }
      reviewed_at { Time.current }
      reviewer_notes { "Approved. Please remember to clock in on time." }
    end

    trait :rejected do
      status { :rejected }
      reviewer { association :user, :manager }
      reviewed_at { Time.current }
      reviewer_notes { "Insufficient evidence for time claim." }
    end

    trait :with_work_session do
      adjustable { association :work_session, :completed }
      original_started_at { adjustable.started_at }
      original_ended_at { adjustable.ended_at }
      original_duration_seconds { adjustable.total_active_seconds }
    end

    trait :with_work_break do
      adjustable { association :work_break, :completed }
      original_started_at { adjustable.started_at }
      original_ended_at { adjustable.ended_at }
      original_duration_seconds { adjustable.duration }
    end
  end
end
