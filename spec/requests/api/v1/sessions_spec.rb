# frozen_string_literal: true

require "rails_helper"

RSpec.describe "Api::V1::Sessions", type: :request do
  let(:user) { create(:user) }
  let(:token) { user.generate_agent_token!(device_name: "Test") }

  describe "GET /api/v1/session/current" do
    context "without active session" do
      it "returns null session" do
        get "/api/v1/session/current", headers: auth_headers(token)

        expect(response).to have_http_status(:ok)
        expect(json_response[:success]).to be true
        expect(json_response[:session]).to be_nil
        expect(json_response[:message]).to eq("No active session")
      end
    end

    context "with active session" do
      let!(:session) { create(:work_session, :active, user: user) }

      it "returns current session" do
        get "/api/v1/session/current", headers: auth_headers(token)

        expect(response).to have_http_status(:ok)
        expect(json_response[:success]).to be true
        expect(json_response[:session][:id]).to eq(session.id)
        expect(json_response[:session][:status]).to eq("active")
      end
    end

    context "without authentication" do
      it "returns unauthorized" do
        get "/api/v1/session/current"

        expect(response).to have_http_status(:unauthorized)
      end
    end
  end

  describe "POST /api/v1/session/start" do
    context "without existing session" do
      it "creates a new work session" do
        expect {
          post "/api/v1/session/start", headers: auth_headers(token)
        }.to change(WorkSession, :count).by(1)

        expect(response).to have_http_status(:ok)
        expect(json_response[:success]).to be true
        expect(json_response[:session][:status]).to eq("active")
        expect(json_response[:message]).to eq("Work session started")
      end

      it "sets the session start time" do
        post "/api/v1/session/start", headers: auth_headers(token)

        expect(json_response[:session][:started_at]).to be_present
      end
    end

    context "with existing active session" do
      let!(:existing_session) { create(:work_session, :active, user: user) }

      it "returns conflict error" do
        post "/api/v1/session/start", headers: auth_headers(token)

        expect(response).to have_http_status(:conflict)
        expect(json_response[:success]).to be false
        expect(json_response[:error]).to eq("You already have an active work session")
      end

      it "does not create a new session" do
        expect {
          post "/api/v1/session/start", headers: auth_headers(token)
        }.not_to change(WorkSession, :count)
      end
    end
  end

  describe "POST /api/v1/session/pause" do
    context "with active session" do
      let!(:session) { create(:work_session, :active, user: user) }

      it "pauses the session" do
        post "/api/v1/session/pause", headers: auth_headers(token)

        expect(response).to have_http_status(:ok)
        expect(json_response[:success]).to be true
        expect(json_response[:session][:status]).to eq("paused")
        expect(json_response[:message]).to eq("Work session paused")
      end

      it "updates session status in database" do
        post "/api/v1/session/pause", headers: auth_headers(token)

        expect(session.reload.status).to eq("paused")
      end
    end

    context "without active session" do
      it "returns not found error" do
        post "/api/v1/session/pause", headers: auth_headers(token)

        expect(response).to have_http_status(:not_found)
        expect(json_response[:error]).to eq("No active work session to pause")
      end
    end

    context "with paused session" do
      let!(:session) { create(:work_session, :paused, user: user) }

      it "returns not found error" do
        post "/api/v1/session/pause", headers: auth_headers(token)

        expect(response).to have_http_status(:not_found)
      end
    end
  end

  describe "POST /api/v1/session/resume" do
    context "with paused session" do
      let!(:session) { create(:work_session, :paused, user: user) }

      it "resumes the session" do
        post "/api/v1/session/resume", headers: auth_headers(token)

        expect(response).to have_http_status(:ok)
        expect(json_response[:success]).to be true
        expect(json_response[:session][:status]).to eq("active")
        expect(json_response[:message]).to eq("Work session resumed")
      end

      it "updates session status in database" do
        post "/api/v1/session/resume", headers: auth_headers(token)

        expect(session.reload.status).to eq("active")
      end
    end

    context "without paused session" do
      it "returns not found error" do
        post "/api/v1/session/resume", headers: auth_headers(token)

        expect(response).to have_http_status(:not_found)
        expect(json_response[:error]).to eq("No paused work session to resume")
      end
    end

    context "with active session" do
      let!(:session) { create(:work_session, :active, user: user) }

      it "returns not found error" do
        post "/api/v1/session/resume", headers: auth_headers(token)

        expect(response).to have_http_status(:not_found)
      end
    end
  end

  describe "POST /api/v1/session/end" do
    context "with active session" do
      let!(:session) { create(:work_session, :active, user: user) }

      it "ends the session" do
        post "/api/v1/session/end", headers: auth_headers(token)

        expect(response).to have_http_status(:ok)
        expect(json_response[:success]).to be true
        expect(json_response[:session][:status]).to eq("completed")
        expect(json_response[:message]).to eq("Work session ended")
      end

      it "sets the end time" do
        post "/api/v1/session/end", headers: auth_headers(token)

        expect(json_response[:session][:ended_at]).to be_present
      end

      it "accepts optional notes" do
        post "/api/v1/session/end",
          params: { notes: "Completed all tasks" },
          headers: auth_headers(token),
          as: :json

        expect(session.reload.notes).to eq("Completed all tasks")
      end
    end

    context "with paused session" do
      let!(:session) { create(:work_session, :paused, user: user) }

      it "ends the session" do
        post "/api/v1/session/end", headers: auth_headers(token)

        expect(response).to have_http_status(:ok)
        expect(json_response[:session][:status]).to eq("completed")
      end
    end

    context "without ongoing session" do
      it "returns not found error" do
        post "/api/v1/session/end", headers: auth_headers(token)

        expect(response).to have_http_status(:not_found)
        expect(json_response[:error]).to eq("No active work session to end")
      end
    end
  end
end
