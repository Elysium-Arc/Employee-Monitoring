# frozen_string_literal: true

FactoryBot.define do
  factory :agent_token do
    user
    token_digest { Digest::SHA256.hexdigest(SecureRandom.hex(32)) }
    device_name { "Test Device" }
    last_used_at { nil }
    revoked_at { nil }

    trait :revoked do
      revoked_at { Time.current }
    end

    trait :used do
      last_used_at { Time.current }
    end
  end
end
