# frozen_string_literal: true

require "rails_helper"

RSpec.describe "WorkSessions", type: :request do
  let(:user) { create(:user, :employee) }
  let(:work_session) { create(:work_session, :active, user: user) }

  before do
    login_as(user, scope: :user)
  end

  describe "POST /work_sessions/start_new" do
    context "when user has no active session" do
      it "creates a new work session and returns JSON" do
        post start_new_work_sessions_path, as: :json

        expect(response).to have_http_status(:created)
        json = JSON.parse(response.body)
        expect(json["id"]).to be_present
        expect(json["status"]).to eq("active")
        expect(json["started_at"]).to be_present
      end

      it "creates a new work session" do
        expect {
          post start_new_work_sessions_path, as: :json
        }.to change(WorkSession, :count).by(1)
      end

      it "broadcasts session event" do
        expect(ActionCable.server).to receive(:broadcast).at_least(:once)
        post start_new_work_sessions_path, as: :json
      end
    end

    context "when user already has an active session" do
      before { work_session }

      it "returns an error" do
        post start_new_work_sessions_path, as: :json

        expect(response).to have_http_status(:unprocessable_entity)
        json = JSON.parse(response.body)
        expect(json["error"]).to be_present
      end

      it "does not create a new session" do
        expect {
          post start_new_work_sessions_path, as: :json
        }.not_to change(WorkSession, :count)
      end
    end
  end

  describe "POST /work_sessions/:id/pause" do
    context "with an active session" do
      before { work_session }

      it "pauses the session and returns JSON" do
        post pause_work_session_path(work_session), as: :json

        expect(response).to have_http_status(:ok)
        json = JSON.parse(response.body)
        expect(json["status"]).to eq("paused")
      end

      it "changes session status to paused" do
        post pause_work_session_path(work_session), as: :json

        work_session.reload
        expect(work_session.status).to eq("paused")
      end

      it "broadcasts session event" do
        expect(ActionCable.server).to receive(:broadcast).at_least(:once)
        post pause_work_session_path(work_session), as: :json
      end
    end

    context "with an already paused session" do
      let(:paused_session) { create(:work_session, :paused, user: user) }

      it "returns an error" do
        post pause_work_session_path(paused_session), as: :json

        expect(response).to have_http_status(:unprocessable_entity)
      end
    end
  end

  describe "POST /work_sessions/:id/resume" do
    context "with a paused session" do
      let(:paused_session) { create(:work_session, :paused, user: user) }

      it "resumes the session and returns JSON" do
        post resume_work_session_path(paused_session), as: :json

        expect(response).to have_http_status(:ok)
        json = JSON.parse(response.body)
        expect(json["status"]).to eq("active")
      end

      it "changes session status to active" do
        post resume_work_session_path(paused_session), as: :json

        paused_session.reload
        expect(paused_session.status).to eq("active")
      end

      it "broadcasts session event" do
        expect(ActionCable.server).to receive(:broadcast).at_least(:once)
        post resume_work_session_path(paused_session), as: :json
      end
    end

    context "with an active session" do
      before { work_session }

      it "returns an error" do
        post resume_work_session_path(work_session), as: :json

        expect(response).to have_http_status(:unprocessable_entity)
      end
    end
  end

  describe "POST /work_sessions/:id/complete" do
    context "with an active session" do
      before { work_session }

      it "completes the session and returns JSON" do
        post complete_work_session_path(work_session), as: :json

        expect(response).to have_http_status(:ok)
        json = JSON.parse(response.body)
        expect(json["status"]).to eq("completed")
        expect(json["ended_at"]).to be_present
      end

      it "changes session status to completed" do
        post complete_work_session_path(work_session), as: :json

        work_session.reload
        expect(work_session.status).to eq("completed")
        expect(work_session.ended_at).to be_present
      end

      it "broadcasts session event" do
        expect(ActionCable.server).to receive(:broadcast).at_least(:once)
        post complete_work_session_path(work_session), as: :json
      end
    end

    context "with a paused session" do
      let(:paused_session) { create(:work_session, :paused, user: user) }

      it "completes the paused session" do
        post complete_work_session_path(paused_session), as: :json

        expect(response).to have_http_status(:ok)
        paused_session.reload
        expect(paused_session.status).to eq("completed")
      end
    end

    context "with notes" do
      before { work_session }

      it "saves the notes" do
        post complete_work_session_path(work_session), params: { notes: "End of day" }, as: :json

        work_session.reload
        expect(work_session.notes).to eq("End of day")
      end
    end
  end

  describe "authorization" do
    let(:other_user) { create(:user) }
    let(:other_session) { create(:work_session, :active, user: other_user) }

    it "does not allow pausing another user's session" do
      post pause_work_session_path(other_session), as: :json
      expect(response).to have_http_status(:forbidden)
    end

    it "does not allow resuming another user's session" do
      other_session.pause!
      post resume_work_session_path(other_session), as: :json
      expect(response).to have_http_status(:forbidden)
    end

    it "does not allow completing another user's session" do
      post complete_work_session_path(other_session), as: :json
      expect(response).to have_http_status(:forbidden)
    end
  end
end
