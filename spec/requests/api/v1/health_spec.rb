# frozen_string_literal: true

require "rails_helper"

RSpec.describe "Api::V1::Health", type: :request do
  describe "GET /api/v1/health" do
    it "returns health status" do
      get "/api/v1/health"

      expect(response).to have_http_status(:ok)
      expect(json_response[:status]).to eq("ok")
      expect(json_response[:version]).to be_present
      expect(json_response[:timestamp]).to be_present
    end

    it "does not require authentication" do
      get "/api/v1/health"

      expect(response).to have_http_status(:ok)
    end
  end
end
