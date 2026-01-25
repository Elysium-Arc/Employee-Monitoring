# frozen_string_literal: true

require "rails_helper"

RSpec.describe "Api::V1::Users", type: :request do
  describe "GET /api/v1/me" do
    context "with valid authentication" do
      let(:user) { create(:user) }
      let(:token) { user.generate_agent_token!(device_name: "Test") }

      it "returns current user info" do
        get "/api/v1/me", headers: auth_headers(token)

        expect(response).to have_http_status(:ok)
        expect(json_response[:success]).to be true
        expect(json_response[:user][:id]).to eq(user.id)
        expect(json_response[:user][:email]).to eq(user.email)
        expect(json_response[:user][:full_name]).to eq(user.full_name)
        expect(json_response[:user][:role]).to eq(user.role)
      end

      it "includes working status" do
        get "/api/v1/me", headers: auth_headers(token)

        expect(json_response[:user][:working]).to be false
        expect(json_response[:user][:current_session]).to be_nil
      end

      context "when user has active session" do
        let!(:work_session) { create(:work_session, :active, user: user) }

        it "includes current session info" do
          get "/api/v1/me", headers: auth_headers(token)

          expect(json_response[:user][:working]).to be true
          expect(json_response[:user][:current_session]).to be_present
          expect(json_response[:user][:current_session][:id]).to eq(work_session.id)
        end
      end

      it "updates token last_used_at" do
        token_record = AgentToken.find_by(token_digest: Digest::SHA256.hexdigest(token))

        expect {
          get "/api/v1/me", headers: auth_headers(token)
        }.to change { token_record.reload.last_used_at }
      end
    end

    context "without authentication" do
      it "returns unauthorized" do
        get "/api/v1/me"

        expect(response).to have_http_status(:unauthorized)
        expect(json_response[:error]).to eq("Invalid or missing authentication token")
      end
    end

    context "with revoked token" do
      let(:user) { create(:user) }
      let(:token) { user.generate_agent_token!(device_name: "Test") }

      before do
        AgentToken.find_by(token_digest: Digest::SHA256.hexdigest(token)).revoke!
      end

      it "returns unauthorized" do
        get "/api/v1/me", headers: auth_headers(token)

        expect(response).to have_http_status(:unauthorized)
      end
    end
  end
end
