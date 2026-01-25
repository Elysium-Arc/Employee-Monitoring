# frozen_string_literal: true

# Skip Rack::Attack configuration entirely in test environment
return if Rails.env.test?

class Rack::Attack
  ### Configure Cache ###
  # Use Rails cache for storing rate limit data
  Rack::Attack.cache.store = ActiveSupport::Cache::MemoryStore.new

  ### Throttle Spammy Clients ###
  # Throttle all requests by IP (60rpm)
  throttle("req/ip", limit: 300, period: 5.minutes) do |req|
    req.ip unless req.path.start_with?("/assets")
  end

  ### API Rate Limits ###

  # Throttle API authentication attempts (5 per minute per IP)
  throttle("api/auth/ip", limit: 5, period: 1.minute) do |req|
    if req.path == "/api/v1/auth/login" && req.post?
      req.ip
    end
  end

  # Throttle API requests by token (100 per minute)
  throttle("api/token", limit: 100, period: 1.minute) do |req|
    if req.path.start_with?("/api/v1/") && req.path != "/api/v1/auth/login"
      # Extract token from Authorization header
      auth_header = req.get_header("HTTP_AUTHORIZATION")
      if auth_header&.start_with?("Bearer ")
        auth_header.sub("Bearer ", "")
      elsif auth_header&.start_with?("Token token=")
        auth_header.match(/Token token="?([^"]+)"?/)&.captures&.first
      end
    end
  end

  # Throttle screenshot uploads (20 per minute per token)
  throttle("api/screenshots", limit: 20, period: 1.minute) do |req|
    if req.path == "/api/v1/screenshots" && req.post?
      auth_header = req.get_header("HTTP_AUTHORIZATION")
      if auth_header&.start_with?("Bearer ")
        auth_header.sub("Bearer ", "")
      end
    end
  end

  # Throttle heartbeats (12 per minute - once every 5 seconds)
  throttle("api/heartbeat", limit: 12, period: 1.minute) do |req|
    if req.path == "/api/v1/activities/heartbeat" && req.post?
      auth_header = req.get_header("HTTP_AUTHORIZATION")
      if auth_header&.start_with?("Bearer ")
        auth_header.sub("Bearer ", "")
      end
    end
  end

  ### Blocklist Bad Actors ###
  # Block requests with suspicious patterns
  blocklist("block/bad-requests") do |req|
    # Block requests trying to access sensitive paths
    sensitive_paths = %w[/wp-admin /phpmyadmin /.env /config/database.yml]
    sensitive_paths.any? { |path| req.path.downcase.include?(path) }
  end

  ### Custom Responses ###
  self.throttled_responder = lambda do |req|
    match_data = req.env["rack.attack.match_data"]
    now = match_data[:epoch_time]

    headers = {
      "Content-Type" => "application/json",
      "Retry-After" => (match_data[:period] - (now % match_data[:period])).to_s,
      "X-RateLimit-Limit" => match_data[:limit].to_s,
      "X-RateLimit-Remaining" => "0",
      "X-RateLimit-Reset" => (now + (match_data[:period] - now % match_data[:period])).to_s
    }

    [
      429,
      headers,
      [ { success: false, error: "Rate limit exceeded. Retry later." }.to_json ]
    ]
  end

  self.blocklisted_responder = lambda do |_req|
    [ 403, { "Content-Type" => "application/json" }, [ { success: false, error: "Forbidden" }.to_json ] ]
  end
end

# Enable Rack::Attack in all environments except test
Rails.application.config.middleware.use Rack::Attack unless Rails.env.test?
