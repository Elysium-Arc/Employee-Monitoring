# frozen_string_literal: true

RSpec.configure do |config|
  config.include Devise::Test::IntegrationHelpers, type: :request
  config.include Warden::Test::Helpers, type: :request

  config.after(:each, type: :request) do
    Warden.test_reset!
  end
end
