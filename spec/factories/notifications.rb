# frozen_string_literal: true

FactoryBot.define do
  factory :notification do
    recipient { association :user }
    actor { association :user }
    notification_type { :long_idle }
    title { "Test Notification" }
    message { "This is a test notification message" }
    metadata { {} }
    read_at { nil }
    emailed_at { nil }

    trait :long_idle do
      notification_type { :long_idle }
      title { "Long idle period detected" }
      message { "Employee has been idle for 35 minutes." }
    end

    trait :missed_shift do
      notification_type { :missed_shift }
      title { "Missed shift" }
      message { "Employee hasn't started their shift." }
    end

    trait :extended_break do
      notification_type { :extended_break }
      title { "Extended break detected" }
      message { "Employee has been on break for 65 minutes." }
    end

    trait :session_auto_ended do
      notification_type { :session_auto_ended }
      title { "Session automatically ended" }
      message { "Your work session was automatically ended due to inactivity." }
    end

    trait :adjustment_requested do
      notification_type { :adjustment_requested }
      title { "Time adjustment requested" }
      message { "Employee has requested a time adjustment." }
    end

    trait :adjustment_approved do
      notification_type { :adjustment_approved }
      title { "Time adjustment approved" }
      message { "Your time adjustment request has been approved." }
    end

    trait :adjustment_rejected do
      notification_type { :adjustment_rejected }
      title { "Time adjustment rejected" }
      message { "Your time adjustment request has been rejected." }
    end

    trait :read do
      read_at { Time.current }
    end

    trait :unread do
      read_at { nil }
    end

    trait :emailed do
      emailed_at { Time.current }
    end

    trait :with_work_session do
      notifiable { association :work_session }
    end

    trait :with_time_adjustment do
      notifiable { association :time_adjustment }
    end
  end
end
