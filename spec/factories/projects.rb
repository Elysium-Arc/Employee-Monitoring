# frozen_string_literal: true

FactoryBot.define do
  factory :project do
    name { Faker::App.name }
    description { Faker::Lorem.paragraph }
    department { nil }
    deadline { 30.days.from_now }
    status { :active }

    trait :active do
      status { :active }
    end

    trait :completed do
      status { :completed }
    end

    trait :on_hold do
      status { :on_hold }
    end

    trait :with_department do
      department { association :department }
    end
  end
end
