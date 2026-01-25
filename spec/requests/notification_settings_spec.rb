# frozen_string_literal: true

require "rails_helper"

RSpec.describe "NotificationSettings", type: :request do
  let(:user) { create(:user) }

  before do
    login_as(user, scope: :user)
  end

  describe "GET /notification_settings" do
    it "returns a successful response" do
      get notification_settings_path
      expect(response).to have_http_status(:success)
    end

    it "creates notification preference if not exists" do
      expect {
        get notification_settings_path
      }.to change(NotificationPreference, :count).by(1)
    end

    context "when preference already exists" do
      let!(:preference) { create(:notification_preference, user: user) }

      it "does not create duplicate preference" do
        expect {
          get notification_settings_path
        }.not_to change(NotificationPreference, :count)
      end
    end
  end

  describe "PATCH /notification_settings" do
    let!(:preference) { create(:notification_preference, user: user) }

    let(:update_params) do
      {
        notification_preference: {
          in_app_long_idle: false,
          in_app_missed_shift: true,
          idle_threshold_minutes: 45,
          break_threshold_minutes: 90,
          quiet_hours_start: "22:00",
          quiet_hours_end: "06:00"
        }
      }
    end

    it "updates the preference" do
      patch notification_settings_path, params: update_params

      preference.reload
      expect(preference.in_app_long_idle).to be false
      expect(preference.idle_threshold_minutes).to eq(45)
      expect(preference.break_threshold_minutes).to eq(90)
    end

    it "redirects to settings page" do
      patch notification_settings_path, params: update_params
      expect(response).to redirect_to(notification_settings_path)
    end

    it "sets flash notice" do
      patch notification_settings_path, params: update_params
      expect(flash[:notice]).to eq("Notification settings updated.")
    end

    context "with JSON format" do
      it "returns the updated preference" do
        patch notification_settings_path, params: update_params, as: :json
        expect(response).to have_http_status(:success)

        json = JSON.parse(response.body)
        expect(json["idle_threshold_minutes"]).to eq(45)
      end
    end

    context "with invalid params" do
      let(:invalid_params) do
        {
          notification_preference: {
            idle_threshold_minutes: 0 # Invalid: must be > 0
          }
        }
      end

      it "does not update and renders show" do
        patch notification_settings_path, params: invalid_params
        expect(response).to have_http_status(:unprocessable_entity)
        expect(preference.reload.idle_threshold_minutes).not_to eq(0)
      end
    end

    context "with turbo_stream format" do
      it "returns turbo stream response" do
        patch notification_settings_path, params: update_params, as: :turbo_stream
        expect(response).to have_http_status(:success)
        expect(response.content_type).to include("text/vnd.turbo-stream.html")
      end
    end
  end
end
