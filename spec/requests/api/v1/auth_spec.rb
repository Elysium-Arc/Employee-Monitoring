# frozen_string_literal: true

require "rails_helper"

RSpec.describe "Api::V1::Auth", type: :request do
  describe "POST /api/v1/auth/login" do
    let!(:user) { create(:user, email: "test@example.com", password: "password123") }

    context "with valid credentials" do
      it "returns a token and user info" do
        post "/api/v1/auth/login",
          params: { email: "test@example.com", password: "password123", device_name: "Test Device" },
          as: :json

        expect(response).to have_http_status(:ok)
        expect(json_response[:success]).to be true
        expect(json_response[:token]).to be_present
        expect(json_response[:user][:email]).to eq("test@example.com")
        expect(json_response[:user][:full_name]).to eq(user.full_name)
      end

      it "creates an agent token" do
        expect {
          post "/api/v1/auth/login",
            params: { email: "test@example.com", password: "password123" },
            as: :json
        }.to change(AgentToken, :count).by(1)
      end
    end

    context "with invalid credentials" do
      it "returns unauthorized for wrong password" do
        post "/api/v1/auth/login",
          params: { email: "test@example.com", password: "wrongpassword" },
          as: :json

        expect(response).to have_http_status(:unauthorized)
        expect(json_response[:success]).to be false
      end

      it "returns unauthorized for non-existent user" do
        post "/api/v1/auth/login",
          params: { email: "nonexistent@example.com", password: "password123" },
          as: :json

        expect(response).to have_http_status(:unauthorized)
      end
    end

    context "with missing credentials" do
      it "returns bad request when email is missing" do
        post "/api/v1/auth/login",
          params: { password: "password123" },
          as: :json

        expect(response).to have_http_status(:bad_request)
        expect(json_response[:error]).to eq("Email and password are required")
      end

      it "returns bad request when password is missing" do
        post "/api/v1/auth/login",
          params: { email: "test@example.com" },
          as: :json

        expect(response).to have_http_status(:bad_request)
      end
    end

    context "with inactive user" do
      let!(:inactive_user) { create(:user, :inactive, email: "inactive@example.com", password: "password123") }

      it "returns forbidden" do
        post "/api/v1/auth/login",
          params: { email: "inactive@example.com", password: "password123" },
          as: :json

        expect(response).to have_http_status(:forbidden)
        expect(json_response[:error]).to eq("Your account has been deactivated")
      end
    end
  end

  describe "DELETE /api/v1/auth/logout" do
    let!(:user) { create(:user) }
    let!(:token) { user.generate_agent_token!(device_name: "Test") }

    context "with valid token" do
      it "revokes the token" do
        delete "/api/v1/auth/logout", headers: auth_headers(token)

        expect(response).to have_http_status(:ok)
        expect(json_response[:success]).to be true
        expect(json_response[:message]).to eq("Logged out successfully")
      end

      it "marks the token as revoked" do
        delete "/api/v1/auth/logout", headers: auth_headers(token)

        agent_token = AgentToken.find_by(token_digest: Digest::SHA256.hexdigest(token))
        expect(agent_token.revoked_at).to be_present
      end
    end

    context "with invalid token" do
      it "returns unauthorized" do
        delete "/api/v1/auth/logout", headers: auth_headers("invalid_token")

        expect(response).to have_http_status(:unauthorized)
      end
    end

    context "without token" do
      it "returns unauthorized" do
        delete "/api/v1/auth/logout"

        expect(response).to have_http_status(:unauthorized)
      end
    end
  end
end
