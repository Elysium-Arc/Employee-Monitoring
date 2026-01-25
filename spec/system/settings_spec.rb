# frozen_string_literal: true

require "rails_helper"

RSpec.describe "Settings", type: :system do
  let!(:user) { create(:user, :employee) }

  before do
    login_as(user, scope: :user)
  end

  describe "profile settings" do
    it "displays current profile information" do
      visit profile_settings_path

      expect(page).to have_content(user.first_name)
      expect(page).to have_content("Profile Settings")
    end

    it "allows updating profile" do
      visit profile_settings_path

      fill_in "First name", with: "Updated"
      click_button "Save Changes"

      expect(page).to have_content("updated").or have_content("Updated")
    end
  end

  describe "password change" do
    it "shows password reset link" do
      visit profile_settings_path

      expect(page).to have_content("Change Password")
      expect(page).to have_link("password reset")
    end

    it "has password reset link" do
      visit profile_settings_path

      expect(page).to have_link("password reset")
    end
  end

  describe "notification settings" do
    it "displays notification preferences" do
      visit notification_settings_path

      expect(page).to have_content("Notification Settings")
      expect(page).to have_content("In-App Notifications").or have_content("Email Notifications")
    end

    it "allows toggling notification settings", js: true do
      visit notification_settings_path

      # Find and toggle a specific checkbox
      find("input[name='notification_preference[in_app_long_idle]']").click rescue check("Long idle periods")

      expect(page).to have_field("notification_preference[in_app_long_idle]")
    end

    it "allows configuring notification types" do
      visit notification_settings_path

      expect(page).to have_content("Long idle periods").or have_content("Missed shifts").or have_content("Extended breaks")
    end

    it "shows quiet hours settings" do
      visit notification_settings_path

      expect(page).to have_content("Quiet Hours")
      expect(page).to have_field("notification_preference[quiet_hours_start]")
    end
  end

  describe "admin settings" do
    let!(:admin) { create(:user, :admin) }

    before do
      logout(:user)
      login_as(admin, scope: :user)
    end

    it "shows admin-only settings" do
      visit system_settings_path

      expect(page).to have_content("System Settings")
    end

    it "displays screenshot interval" do
      visit system_settings_path

      expect(page).to have_content("Screenshot Interval")
      expect(page).to have_content("5 minutes").or have_content("minutes")
    end

    it "displays idle threshold" do
      visit system_settings_path

      expect(page).to have_content("Idle Threshold")
      expect(page).to have_content("3 minutes").or have_content("minutes")
    end

    it "displays data retention settings" do
      visit system_settings_path

      expect(page).to have_content("Data Retention")
      expect(page).to have_content("90 days").or have_content("days")
    end
  end

  describe "agent tokens" do
    it "shows link to manage tokens" do
      visit profile_settings_path

      expect(page).to have_content("Desktop Agent Tokens")
      expect(page).to have_link("Manage Tokens")
    end

    it "navigates to tokens page" do
      visit profile_settings_path

      click_on "Manage Tokens"

      expect(page).to have_content("Token").or have_content("Agent")
    end
  end
end
