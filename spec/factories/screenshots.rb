# frozen_string_literal: true

FactoryBot.define do
  factory :screenshot do
    user
    work_session { association :work_session, user: user }
    captured_at { Time.current }
    activity_level { :active }
    mouse_clicks { rand(0..100) }
    keystrokes { rand(0..500) }
    current_window_title { "VS Code - project.rb" }
    current_app_name { "VS Code" }

    trait :idle do
      activity_level { :idle }
      mouse_clicks { 0 }
      keystrokes { 0 }
    end

    trait :active do
      activity_level { :active }
    end
  end
end
