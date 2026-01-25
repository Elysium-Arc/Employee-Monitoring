# frozen_string_literal: true

FactoryBot.define do
  factory :department do
    sequence(:name) { |n| "#{Faker::Commerce.department(max: 1)} #{n}" }
    description { Faker::Lorem.sentence }
    expected_shift_start { "09:00" }
    shift_grace_period_minutes { 30 }

    trait :with_manager do
      after(:create) do |department|
        manager = create(:user, :manager, department: department)
        department.update!(manager: manager)
      end
    end

    trait :no_shift_settings do
      expected_shift_start { nil }
      shift_grace_period_minutes { nil }
    end
  end
end
