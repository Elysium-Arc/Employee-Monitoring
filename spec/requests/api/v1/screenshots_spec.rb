# frozen_string_literal: true

require "rails_helper"

RSpec.describe "Api::V1::Screenshots", type: :request do
  let(:user) { create(:user) }
  let(:token) { user.generate_agent_token!(device_name: "Test") }

  describe "POST /api/v1/screenshots" do
    context "without active work session" do
      it "returns error" do
        post "/api/v1/screenshots",
          params: { captured_at: Time.current.iso8601, activity_level: "active" },
          headers: auth_headers(token),
          as: :json

        expect(response).to have_http_status(:unprocessable_entity)
        expect(json_response[:error]).to include("active work session")
      end
    end

    context "without authentication" do
      it "returns unauthorized" do
        post "/api/v1/screenshots",
          params: { captured_at: Time.current.iso8601 },
          as: :json

        expect(response).to have_http_status(:unauthorized)
      end
    end

    context "with active work session" do
      let!(:session) { create(:work_session, :active, user: user) }

      it "requires an image" do
        post "/api/v1/screenshots",
          params: { captured_at: Time.current.iso8601, activity_level: "active" },
          headers: auth_headers(token),
          as: :json

        expect(response).to have_http_status(:bad_request)
        expect(json_response[:error]).to eq("Image is required")
      end
    end
  end

  describe "POST /api/v1/screenshots/batch" do
    context "without active work session" do
      it "returns error" do
        post "/api/v1/screenshots/batch",
          params: { screenshots: [ { captured_at: Time.current.iso8601 } ] },
          headers: auth_headers(token),
          as: :json

        expect(response).to have_http_status(:unprocessable_entity)
        expect(json_response[:error]).to include("active work session")
      end
    end

    context "with active work session" do
      let!(:session) { create(:work_session, :active, user: user) }

      it "creates multiple screenshots" do
        screenshots_data = [
          { captured_at: 5.minutes.ago.iso8601, mouse_clicks: 60, keystrokes: 100 },
          { captured_at: 3.minutes.ago.iso8601, mouse_clicks: 70, keystrokes: 100 },
          { captured_at: 1.minute.ago.iso8601, mouse_clicks: 0, keystrokes: 0 }
        ]

        expect {
          post "/api/v1/screenshots/batch",
            params: { screenshots: screenshots_data },
            headers: auth_headers(token),
            as: :json
        }.to change(Screenshot, :count).by(3)

        expect(response).to have_http_status(:ok)
        expect(json_response[:success]).to be true
        expect(json_response[:uploaded_count]).to eq(3)
      end
    end
  end
end
