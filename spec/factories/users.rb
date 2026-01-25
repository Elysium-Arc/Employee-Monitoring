# frozen_string_literal: true

FactoryBot.define do
  factory :user do
    first_name { Faker::Name.first_name }
    last_name { Faker::Name.last_name }
    email { Faker::Internet.unique.email }
    password { "password123" }
    password_confirmation { "password123" }
    role { :employee }
    active { true }
    department { nil }

    trait :admin do
      role { :admin }
    end

    trait :manager do
      role { :manager }
    end

    trait :employee do
      role { :employee }
    end

    trait :inactive do
      active { false }
    end

    trait :with_department do
      department { association :department }
    end
  end
end
