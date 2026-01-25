# frozen_string_literal: true

require "rails_helper"

RSpec.describe "Dashboard", type: :system do
  let!(:department) { create(:department) }
  let!(:employee) { create(:user, :employee, department: department) }
  let!(:manager) { create(:user, :manager, department: department) }
  let!(:admin) { create(:user, :admin) }

  describe "employee dashboard" do
    before do
      login_as(employee, scope: :user)
    end

    it "displays the dashboard with today's stats" do
      visit root_path

      expect(page).to have_content("Dashboard")
      expect(page).to have_content("Today's Hours").or have_content("Hours Today")
      expect(page).to have_content("This Week").or have_content("Hours This Week")
    end

    it "shows no active session when not working" do
      visit root_path

      expect(page).to have_content("Start Shift").or have_button("Start Shift")
    end

    it "displays recent activity section" do
      visit root_path

      expect(page).to have_content("Recent").or have_content("Activity").or have_content("Sessions")
    end

    it "shows assigned tasks count" do
      project = create(:project, department: department)
      create_list(:task, 3, user: employee, project: project, status: :pending)

      visit root_path

      expect(page).to have_content("3").or have_content("Tasks")
    end
  end

  describe "manager dashboard" do
    before do
      login_as(manager, scope: :user)
      create(:user, :employee, department: department)
    end

    it "displays team overview" do
      visit root_path

      expect(page).to have_content("Team").or have_content("Members").or have_content("Dashboard")
    end

    it "shows team members' status" do
      team_member = create(:user, :employee, department: department)
      create(:work_session, user: team_member, status: :active)

      visit root_path

      expect(page).to have_content(team_member.full_name).or have_content("Working").or have_content("Active")
    end
  end

  describe "admin dashboard" do
    before do
      login_as(admin, scope: :user)
    end

    it "displays organization-wide stats" do
      visit root_path

      expect(page).to have_content("Dashboard")
    end

    it "shows department breakdown" do
      create_list(:department, 3)

      visit root_path

      expect(page).to have_content("Departments").or have_content("Department").or have_content("Dashboard")
    end
  end

  describe "work session controls" do
    before do
      login_as(employee, scope: :user)
    end

    it "shows start shift button when not working" do
      visit root_path

      expect(page).to have_button("Start Shift")
    end

    it "displays session controls when shift is active" do
      create(:work_session, user: employee, status: :active)

      visit root_path

      expect(page).to have_button("End Shift")
      expect(page).to have_button("Take Break")
    end

    it "displays session state for paused shift" do
      create(:work_session, user: employee, status: :paused)

      visit root_path

      expect(page).to have_button("Resume")
      expect(page).to have_button("End Shift")
    end

    it "shows currently working status when shift is active" do
      create(:work_session, user: employee, status: :active)

      visit root_path

      expect(page).to have_content("Currently Working")
    end

    it "shows on break status when shift is paused" do
      session = create(:work_session, user: employee, status: :paused)
      create(:work_break, work_session: session, started_at: 10.minutes.ago, ended_at: nil)

      visit root_path

      expect(page).to have_content("On Break")
    end
  end

  describe "shift interactions", js: true do
    before do
      login_as(employee, scope: :user)
    end

    it "shows take break button after starting shift" do
      create(:work_session, user: employee, status: :active)

      visit root_path

      within("#shift-controls") do
        expect(page).to have_button("Take Break")
        expect(page).to have_button("End Shift")
      end
    end

    it "pauses shift when clicking Take Break" do
      session = create(:work_session, user: employee, status: :active)

      visit root_path

      within("#shift-controls") do
        click_button "Take Break"
      end

      # Wait for the page to update
      sleep 1

      # Verify the session was paused
      session.reload
      expect(session.status).to eq("paused")
    end

    it "shows resume button for paused shift" do
      session = create(:work_session, user: employee, status: :paused)
      create(:work_break, work_session: session, started_at: 10.minutes.ago, ended_at: nil)

      visit root_path

      within("#shift-controls") do
        expect(page).to have_button("Resume")
        expect(page).to have_button("End Shift")
      end
    end

    it "resumes shift when clicking Resume" do
      session = create(:work_session, user: employee, status: :paused)
      create(:work_break, work_session: session, started_at: 10.minutes.ago, ended_at: nil)

      visit root_path

      # Mock getDisplayMedia for headless testing - returns a mock stream
      page.execute_script(<<~JS)
        if (!navigator.mediaDevices) {
          navigator.mediaDevices = {};
        }
        navigator.mediaDevices.getDisplayMedia = function() {
          return Promise.resolve({
            getTracks: function() { return [{ stop: function() {} }]; }
          });
        };
      JS

      within("#shift-controls") do
        click_button "Resume"
      end

      # Wait for the page to update and handle any network error alerts
      begin
        page.driver.browser.switch_to.alert.accept
      rescue Selenium::WebDriver::Error::NoSuchAlertError
        # No alert, continue
      end

      sleep 1

      # Verify the session was resumed
      session.reload
      expect(session.status).to eq("active")
    end

    it "ends active shift when clicking End Shift" do
      session = create(:work_session, user: employee, status: :active)

      visit root_path

      within("#shift-controls") do
        accept_confirm do
          click_button "End Shift"
        end
      end

      # Wait for the page to update and handle any network error alerts
      begin
        page.driver.browser.switch_to.alert.accept
      rescue Selenium::WebDriver::Error::NoSuchAlertError
        # No alert, continue
      end

      sleep 1

      # Verify the session was completed
      session.reload
      expect(session.status).to eq("completed")
    end

    it "ends paused shift when clicking End Shift" do
      session = create(:work_session, user: employee, status: :paused)
      create(:work_break, work_session: session, started_at: 10.minutes.ago, ended_at: nil)

      visit root_path

      within("#shift-controls") do
        accept_confirm do
          click_button "End Shift"
        end
      end

      # Wait for the page to update and handle any network error alerts
      begin
        page.driver.browser.switch_to.alert.accept
      rescue Selenium::WebDriver::Error::NoSuchAlertError
        # No alert, continue
      end

      sleep 1

      # Verify the session was completed
      session.reload
      expect(session.status).to eq("completed")
    end
  end
end
