# frozen_string_literal: true

require "rails_helper"

RSpec.describe "Api::V1::Activities", type: :request do
  let(:user) { create(:user) }
  let(:token) { user.generate_agent_token!(device_name: "Test") }

  describe "POST /api/v1/activities" do
    context "with active work session" do
      let!(:session) { create(:work_session, :active, user: user) }

      context "with valid activity type" do
        it "creates an activity log" do
          expect {
            post "/api/v1/activities",
              params: { activity_type: "app_switch", metadata: { app_name: "VS Code" } },
              headers: auth_headers(token),
              as: :json
          }.to change(ActivityLog, :count).by(1)

          expect(response).to have_http_status(:ok)
          expect(json_response[:success]).to be true
          expect(json_response[:activity][:activity_type]).to eq("app_switch")
        end

        it "stores metadata" do
          post "/api/v1/activities",
            params: { activity_type: "app_switch", metadata: { app_name: "Chrome", url: "https://example.com" } },
            headers: auth_headers(token),
            as: :json

          activity = ActivityLog.last
          expect(activity.metadata["app_name"]).to eq("Chrome")
          expect(activity.metadata["url"]).to eq("https://example.com")
        end

        it "associates activity with work session" do
          post "/api/v1/activities",
            params: { activity_type: "app_switch" },
            headers: auth_headers(token),
            as: :json

          activity = ActivityLog.last
          expect(activity.work_session).to eq(session)
        end
      end

      context "with invalid activity type" do
        it "returns bad request" do
          post "/api/v1/activities",
            params: { activity_type: "invalid_type" },
            headers: auth_headers(token),
            as: :json

          expect(response).to have_http_status(:bad_request)
          expect(json_response[:success]).to be false
        end
      end
    end

    context "without active work session" do
      it "returns error" do
        post "/api/v1/activities",
          params: { activity_type: "app_switch" },
          headers: auth_headers(token),
          as: :json

        expect(response).to have_http_status(:unprocessable_entity)
        expect(json_response[:error]).to include("active work session")
      end
    end

    context "without authentication" do
      it "returns unauthorized" do
        post "/api/v1/activities",
          params: { activity_type: "app_switch" },
          as: :json

        expect(response).to have_http_status(:unauthorized)
      end
    end
  end

  describe "POST /api/v1/activities/heartbeat" do
    context "with active session" do
      let!(:session) { create(:work_session, :active, user: user) }

      it "returns session status" do
        post "/api/v1/activities/heartbeat",
          params: { idle_seconds: 30 },
          headers: auth_headers(token),
          as: :json

        expect(response).to have_http_status(:ok)
        expect(json_response[:success]).to be true
        expect(json_response[:session_status]).to eq("active")
        expect(json_response[:message]).to eq("Heartbeat received")
      end

      it "creates a heartbeat activity log" do
        expect {
          post "/api/v1/activities/heartbeat",
            params: { idle_seconds: 0 },
            headers: auth_headers(token),
            as: :json
        }.to change(ActivityLog, :count).by(1)

        expect(ActivityLog.last.activity_type).to eq("heartbeat")
      end

      it "stores idle_seconds in metadata" do
        post "/api/v1/activities/heartbeat",
          params: { idle_seconds: 120 },
          headers: auth_headers(token),
          as: :json

        expect(ActivityLog.last.metadata["idle_seconds"]).to eq(120)
      end
    end

    context "without active session" do
      it "returns not found error" do
        post "/api/v1/activities/heartbeat",
          params: { idle_seconds: 0 },
          headers: auth_headers(token),
          as: :json

        expect(response).to have_http_status(:not_found)
        expect(json_response[:error]).to eq("No active work session")
      end
    end
  end
end
