# frozen_string_literal: true

module ApiHelpers
  def json_response
    JSON.parse(response.body, symbolize_names: true)
  end

  def auth_headers(token)
    { "Authorization" => "Bearer #{token}" }
  end

  def json_headers
    { "Content-Type" => "application/json" }
  end

  def authenticated_headers(token)
    auth_headers(token).merge(json_headers)
  end

  def create_authenticated_user(user = nil)
    user ||= create(:user)
    token = user.generate_agent_token!(device_name: "RSpec Test")
    [ user, token ]
  end

  # Helper to make JSON API requests with auth
  def api_get(path, token:, params: {})
    get path, params: params, headers: auth_headers(token)
  end

  def api_post(path, token:, params: {})
    post path, params: params, headers: auth_headers(token), as: :json
  end

  def api_delete(path, token:, params: {})
    delete path, params: params, headers: auth_headers(token), as: :json
  end
end
