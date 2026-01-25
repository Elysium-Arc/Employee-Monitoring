# frozen_string_literal: true

Rails.application.configure do
  # Enable Lograge for structured logging
  config.lograge.enabled = true

  # Use JSON format for easy parsing by log aggregators
  config.lograge.formatter = Lograge::Formatters::Json.new

  # Keep original Rails logger for development readability
  config.lograge.formatter = Lograge::Formatters::KeyValue.new if Rails.env.development?

  # Include additional custom data in logs
  config.lograge.custom_options = lambda do |event|
    {
      # Request info
      request_id: event.payload[:request_id],
      host: event.payload[:host],
      remote_ip: event.payload[:remote_ip],

      # User info (if available)
      user_id: event.payload[:user_id],
      user_role: event.payload[:user_role],

      # Timing details
      db_time: event.payload[:db_runtime]&.round(2),
      view_time: event.payload[:view_runtime]&.round(2),

      # Additional context
      params: event.payload[:params]&.except(
        "controller", "action", "format", "id",
        "password", "password_confirmation", "authenticity_token"
      )&.presence,

      # Exception info (if any)
      exception: event.payload[:exception]&.first,
      exception_message: event.payload[:exception_object]&.message
    }.compact
  end

  # Add custom data to the payload via ApplicationController
  config.lograge.custom_payload do |controller|
    {
      host: controller.request.host,
      remote_ip: controller.request.remote_ip,
      request_id: controller.request.request_id,
      user_id: controller.current_user&.id,
      user_role: controller.current_user&.role
    }
  end

  # Ignore certain actions (like health checks)
  config.lograge.ignore_actions = [
    "Rails::HealthController#show"
  ]

  # Keep original logger for errors and other log levels
  config.lograge.keep_original_rails_log = false

  # Log to STDOUT in production for container environments
  if Rails.env.production?
    config.lograge.logger = ActiveSupport::Logger.new($stdout)
  end
end
