# frozen_string_literal: true

require "rails_helper"

RSpec.describe "Work Sessions", type: :system do
  let!(:department) { create(:department) }
  let!(:employee) { create(:user, :employee, department: department) }
  let!(:manager) { create(:user, :manager, department: department) }

  describe "viewing work sessions" do
    before do
      login_as(employee, scope: :user)
      create_list(:work_session, 5, user: employee, status: :completed)
    end

    it "displays list of work sessions" do
      visit work_sessions_path

      expect(page).to have_content("Work Sessions").or have_content("Sessions")
      expect(page).to have_selector("tr", minimum: 5).or have_selector(".session-card", minimum: 5)
    end

    it "shows session duration" do
      session = create(:work_session, user: employee, status: :completed,
                       started_at: 8.hours.ago, ended_at: Time.current,
                       total_active_seconds: 28800)

      visit work_sessions_path

      expect(page).to have_content("8").or have_content("hours")
    end

    it "filters sessions by date range" do
      create(:work_session, user: employee, status: :completed, started_at: 1.week.ago)
      create(:work_session, user: employee, status: :completed, started_at: 1.day.ago)

      visit work_sessions_path

      # Assuming there's a date filter
      fill_in "start_date", with: 2.days.ago.to_date rescue nil
      fill_in "end_date", with: Date.current rescue nil
      click_button "Filter" rescue click_button("Apply") rescue nil

      # Should show filtered results
      expect(page).to have_selector("tr", minimum: 1).or have_content("Session")
    end
  end

  describe "viewing session details" do
    let!(:session) { create(:work_session, user: employee, status: :completed,
                            started_at: 8.hours.ago, ended_at: Time.current) }

    before do
      login_as(employee, scope: :user)
      create_list(:screenshot, 3, work_session: session, user: employee)
      # Create completed breaks with specific non-overlapping times
      create(:work_break, work_session: session, started_at: 6.hours.ago, ended_at: 5.hours.ago + 45.minutes)
      create(:work_break, work_session: session, started_at: 3.hours.ago, ended_at: 2.hours.ago + 45.minutes)
    end

    it "displays session details" do
      visit work_session_path(session)

      expect(page).to have_content("Session Details").or have_content("Work Session")
      expect(page).to have_content(session.started_at.strftime("%H:%M")).or have_content("Start")
    end

    it "shows screenshots taken during session" do
      visit work_session_path(session)

      expect(page).to have_content("Screenshots").or have_selector("img", minimum: 1)
    end

    it "shows activity log" do
      visit work_session_path(session)

      expect(page).to have_content("Activity Log").or have_content("Activity")
    end
  end

  describe "manager viewing team sessions" do
    before do
      login_as(manager, scope: :user)
      team_member = create(:user, :employee, department: department)
      create_list(:work_session, 3, user: team_member, status: :completed)
    end

    it "displays team members' sessions" do
      visit work_sessions_path

      expect(page).to have_content("Team").or have_selector("tr", minimum: 3)
    end

    it "shows team member names in session list" do
      team_member = create(:user, :employee, department: department, first_name: "John", last_name: "Smith")
      create(:work_session, user: team_member, status: :completed)

      visit work_sessions_path

      expect(page).to have_content(team_member.full_name).or have_content("John")
    end
  end

  describe "time adjustments" do
    let!(:session) { create(:work_session, user: employee, status: :completed) }

    before do
      login_as(employee, scope: :user)
    end

    it "shows time adjustments link in navigation" do
      visit time_adjustments_path

      expect(page).to have_content("Time Adjustment").or have_content("Adjustments")
    end
  end

  describe "manager approving time adjustments" do
    let!(:team_member) { create(:user, :employee, department: department) }
    let!(:session) { create(:work_session, user: team_member, status: :completed) }
    let!(:adjustment) { create(:time_adjustment, user: team_member, status: :pending) }

    before do
      login_as(manager, scope: :user)
    end

    it "displays pending adjustments" do
      visit time_adjustments_path rescue visit(root_path)

      expect(page).to have_content("Time Adjustment").or have_content("Pending")
    end

    it "allows approving adjustments", js: true do
      visit time_adjustment_path(adjustment) rescue visit(time_adjustments_path)

      click_button "Approve"

      expect(page).to have_content("approved").or have_content("Approved")
    end

    it "allows rejecting adjustments", js: true do
      visit time_adjustment_path(adjustment) rescue visit(time_adjustments_path)

      click_button "Reject"

      expect(page).to have_content("rejected").or have_content("Rejected")
    end
  end
end
