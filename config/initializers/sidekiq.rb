# frozen_string_literal: true

redis_url = ENV.fetch("REDIS_URL") { "redis://localhost:6380/1" }

Sidekiq.configure_server do |config|
  config.redis = { url: redis_url }

  # Configure cron jobs
  schedule_file = Rails.root.join("config/sidekiq_schedule.yml")
  if File.exist?(schedule_file)
    Sidekiq::Cron::Job.load_from_hash YAML.load_file(schedule_file)
  end
end

Sidekiq.configure_client do |config|
  config.redis = { url: redis_url }
end
