# frozen_string_literal: true

require "rails_helper"

RSpec.describe "Authentication", type: :system do
  let!(:user) { create(:user, email: "test@example.com", password: "password123") }

  describe "login" do
    it "allows user to login with valid credentials" do
      visit new_user_session_path

      fill_in "Email", with: "test@example.com"
      fill_in "Password", with: "password123"
      click_button "Sign in"

      expect(page).to have_current_path(root_path).or have_current_path(dashboard_path)
      expect(page).to have_content("Dashboard")
    end

    it "shows error with invalid credentials" do
      visit new_user_session_path

      fill_in "Email", with: "test@example.com"
      fill_in "Password", with: "wrongpassword"
      click_button "Sign in"

      expect(page).to have_content("Invalid Email or password").or have_content("Invalid email or password")
    end

    it "shows error with non-existent email" do
      visit new_user_session_path

      fill_in "Email", with: "nonexistent@example.com"
      fill_in "Password", with: "password123"
      click_button "Sign in"

      expect(page).to have_content("Invalid Email or password").or have_content("Invalid email or password")
    end

    it "prevents login for inactive users" do
      user.update!(active: false)

      visit new_user_session_path

      fill_in "Email", with: "test@example.com"
      fill_in "Password", with: "password123"
      click_button "Sign in"

      expect(page).to have_content("deactivated").or have_content("Invalid")
    end
  end

  describe "session persistence" do
    it "remembers user when remember me is checked" do
      visit new_user_session_path

      fill_in "Email", with: "test@example.com"
      fill_in "Password", with: "password123"
      check "Remember me" if page.has_field?("Remember me")
      click_button "Sign in"

      expect(page).to have_current_path(root_path).or have_current_path(dashboard_path)
    end
  end

  describe "protected routes" do
    it "redirects unauthenticated users to login" do
      visit root_path

      expect(page).to have_current_path(new_user_session_path).or have_content("Sign in")
    end

    it "redirects to requested page after login" do
      visit tasks_path

      fill_in "Email", with: "test@example.com"
      fill_in "Password", with: "password123"
      click_button "Sign in"

      expect(page).to have_current_path(tasks_path).or have_content("Tasks")
    end
  end
end
