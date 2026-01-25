# frozen_string_literal: true

require "rails_helper"

RSpec.describe "AgentTokens", type: :request do
  let(:admin) { create(:user, :admin) }
  let(:manager) { create(:user, :manager) }
  let(:employee) { create(:user, :employee) }

  describe "GET /users/:user_id/agent_tokens" do
    context "as the token owner" do
      before { login_as(employee, scope: :user) }

      it "returns successful response" do
        get user_agent_tokens_path(employee)
        expect(response).to have_http_status(:ok)
      end

      it "lists user's tokens" do
        employee.generate_agent_token!(device_name: "Test Device")
        get user_agent_tokens_path(employee)
        expect(response.body).to include("Test Device")
      end
    end

    context "as an admin" do
      before { login_as(admin, scope: :user) }

      it "can view another user's tokens" do
        get user_agent_tokens_path(employee)
        expect(response).to have_http_status(:ok)
      end
    end

    context "as another user" do
      let(:other_employee) { create(:user, :employee) }

      before { login_as(other_employee, scope: :user) }

      it "denies access to another user's tokens" do
        get user_agent_tokens_path(employee)
        expect(response).to redirect_to(root_path)
      end
    end
  end

  describe "POST /users/:user_id/agent_tokens" do
    context "as the token owner" do
      before { login_as(employee, scope: :user) }

      it "creates a new token" do
        expect {
          post user_agent_tokens_path(employee), params: { device_name: "New Device" }
        }.to change(AgentToken, :count).by(1)
      end

      it "redirects to tokens index" do
        post user_agent_tokens_path(employee), params: { device_name: "New Device" }
        expect(response).to redirect_to(user_agent_tokens_path(employee))
      end

      it "shows the generated token in flash" do
        post user_agent_tokens_path(employee), params: { device_name: "New Device" }
        expect(flash[:notice]).to include("Token generated")
      end

      it "stores device name" do
        post user_agent_tokens_path(employee), params: { device_name: "My Laptop" }
        expect(AgentToken.last.device_name).to eq("My Laptop")
      end
    end

    context "as JSON request" do
      before { login_as(employee, scope: :user) }

      it "returns the token" do
        post user_agent_tokens_path(employee), params: { device_name: "Test" }, as: :json
        expect(response).to have_http_status(:created)
        expect(JSON.parse(response.body)["token"]).to be_present
      end
    end

    context "as an admin" do
      before { login_as(admin, scope: :user) }

      it "can create token for another user" do
        expect {
          post user_agent_tokens_path(employee), params: { device_name: "Admin Created" }
        }.to change(employee.agent_tokens, :count).by(1)
      end
    end

    context "as another user" do
      let(:other_employee) { create(:user, :employee) }

      before { login_as(other_employee, scope: :user) }

      it "denies access" do
        post user_agent_tokens_path(employee), params: { device_name: "Test" }
        expect(response).to redirect_to(root_path)
      end
    end
  end

  describe "DELETE /users/:user_id/agent_tokens/:id" do
    let!(:agent_token) { employee.agent_tokens.create!(token_digest: Digest::SHA256.hexdigest("test"), device_name: "Test") }

    context "as the token owner" do
      before { login_as(employee, scope: :user) }

      it "deletes the token" do
        expect {
          delete user_agent_token_path(employee, agent_token)
        }.to change(AgentToken, :count).by(-1)
      end

      it "redirects to tokens index" do
        delete user_agent_token_path(employee, agent_token)
        expect(response).to redirect_to(user_agent_tokens_path(employee))
      end

      it "shows success message" do
        delete user_agent_token_path(employee, agent_token)
        expect(flash[:notice]).to include("deleted")
      end
    end

    context "as an admin" do
      before { login_as(admin, scope: :user) }

      it "can delete another user's token" do
        expect {
          delete user_agent_token_path(employee, agent_token)
        }.to change(AgentToken, :count).by(-1)
      end
    end

    context "as another user" do
      let(:other_employee) { create(:user, :employee) }

      before { login_as(other_employee, scope: :user) }

      it "denies access" do
        delete user_agent_token_path(employee, agent_token)
        expect(response).to redirect_to(root_path)
      end
    end
  end

  describe "POST /users/:user_id/agent_tokens/:id/revoke" do
    let!(:agent_token) { employee.agent_tokens.create!(token_digest: Digest::SHA256.hexdigest("test"), device_name: "Test") }

    context "as the token owner" do
      before { login_as(employee, scope: :user) }

      it "revokes the token" do
        post revoke_user_agent_token_path(employee, agent_token)
        expect(agent_token.reload.revoked_at).to be_present
      end

      it "redirects to tokens index" do
        post revoke_user_agent_token_path(employee, agent_token)
        expect(response).to redirect_to(user_agent_tokens_path(employee))
      end

      it "shows success message" do
        post revoke_user_agent_token_path(employee, agent_token)
        expect(flash[:notice]).to include("revoked")
      end
    end

    context "as an admin" do
      before { login_as(admin, scope: :user) }

      it "can revoke another user's token" do
        post revoke_user_agent_token_path(employee, agent_token)
        expect(agent_token.reload.revoked_at).to be_present
      end
    end

    context "as another user" do
      let(:other_employee) { create(:user, :employee) }

      before { login_as(other_employee, scope: :user) }

      it "denies access" do
        post revoke_user_agent_token_path(employee, agent_token)
        expect(response).to redirect_to(root_path)
      end
    end
  end
end
