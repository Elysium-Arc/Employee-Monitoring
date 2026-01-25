# frozen_string_literal: true

require "rails_helper"

RSpec.describe "Settings", type: :request do
  let(:admin) { create(:user, :admin) }
  let(:manager) { create(:user, :manager) }
  let(:employee) { create(:user, :employee) }

  describe "GET /settings" do
    context "as an employee" do
      before { login_as(employee, scope: :user) }

      it "redirects to profile settings" do
        get settings_path
        expect(response).to redirect_to(profile_settings_path)
      end
    end
  end

  describe "GET /settings/profile" do
    context "as an employee" do
      before { login_as(employee, scope: :user) }

      it "returns successful response" do
        get profile_settings_path
        expect(response).to have_http_status(:ok)
      end

      it "shows user profile" do
        get profile_settings_path
        expect(response.body).to include(employee.first_name)
      end
    end

    context "when not logged in" do
      it "redirects to sign in" do
        get profile_settings_path
        expect(response).to redirect_to(new_user_session_path)
      end
    end
  end

  describe "PATCH /settings/profile" do
    context "as an employee" do
      before { login_as(employee, scope: :user) }

      it "updates first name" do
        patch update_profile_settings_path, params: { user: { first_name: "NewName" } }
        expect(employee.reload.first_name).to eq("NewName")
      end

      it "updates last name" do
        patch update_profile_settings_path, params: { user: { last_name: "NewLast" } }
        expect(employee.reload.last_name).to eq("NewLast")
      end

      it "redirects to profile settings" do
        patch update_profile_settings_path, params: { user: { first_name: "Test" } }
        expect(response).to redirect_to(profile_settings_path)
      end

      it "shows success message" do
        patch update_profile_settings_path, params: { user: { first_name: "Test" } }
        expect(flash[:notice]).to include("updated successfully")
      end

      context "with invalid params" do
        it "renders profile form with errors" do
          patch update_profile_settings_path, params: { user: { first_name: "" } }
          expect(response).to have_http_status(:unprocessable_entity)
        end
      end
    end
  end

  describe "GET /settings/tokens" do
    context "as an employee" do
      before { login_as(employee, scope: :user) }

      it "returns successful response" do
        get tokens_settings_path
        expect(response).to have_http_status(:ok)
      end

      it "lists agent tokens" do
        employee.generate_agent_token!(device_name: "Test Device")
        get tokens_settings_path
        expect(response.body).to include("Test Device")
      end
    end
  end

  describe "GET /settings/notifications" do
    context "as an employee" do
      before { login_as(employee, scope: :user) }

      it "returns successful response" do
        get notifications_settings_path
        expect(response).to have_http_status(:ok)
      end
    end
  end

  describe "PATCH /settings/notifications" do
    context "as an employee" do
      before { login_as(employee, scope: :user) }

      it "redirects to notifications settings" do
        patch update_notifications_settings_path
        expect(response).to redirect_to(notifications_settings_path)
      end

      it "shows success message" do
        patch update_notifications_settings_path
        expect(flash[:notice]).to include("updated")
      end
    end
  end

  describe "GET /settings/system" do
    context "as an admin" do
      before { login_as(admin, scope: :user) }

      it "returns successful response" do
        get system_settings_path
        expect(response).to have_http_status(:ok)
      end

      it "shows system settings" do
        get system_settings_path
        expect(response).to have_http_status(:ok)
      end
    end

    context "as a manager" do
      before { login_as(manager, scope: :user) }

      it "denies access" do
        get system_settings_path
        expect(response).to redirect_to(root_path)
      end
    end

    context "as an employee" do
      before { login_as(employee, scope: :user) }

      it "denies access" do
        get system_settings_path
        expect(response).to redirect_to(root_path)
      end
    end
  end

  describe "PATCH /settings/system" do
    context "as an admin" do
      before { login_as(admin, scope: :user) }

      it "redirects to system settings" do
        patch update_system_settings_path
        expect(response).to redirect_to(system_settings_path)
      end

      it "shows success message" do
        patch update_system_settings_path
        expect(flash[:notice]).to include("updated")
      end
    end

    context "as a non-admin" do
      before { login_as(employee, scope: :user) }

      it "denies access" do
        patch update_system_settings_path
        expect(response).to redirect_to(root_path)
      end
    end
  end
end
