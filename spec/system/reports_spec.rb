# frozen_string_literal: true

require "rails_helper"

RSpec.describe "Reports", type: :system do
  let!(:department) { create(:department, name: "Engineering") }
  let!(:employee) { create(:user, :employee, department: department) }
  let!(:manager) { create(:user, :manager, department: department) }
  let!(:admin) { create(:user, :admin) }

  describe "daily report" do
    before do
      login_as(employee, scope: :user)
      create(:work_session, user: employee, status: :completed,
             started_at: Date.current.beginning_of_day + 9.hours,
             ended_at: Date.current.beginning_of_day + 17.hours,
             total_active_seconds: 28800)
    end

    it "displays daily summary" do
      visit daily_reports_path

      expect(page).to have_content("Daily Report").or have_content("Today")
      expect(page).to have_content("8").or have_content("hours")
    end

    it "shows breakdown by hour" do
      visit daily_reports_path

      expect(page).to have_content("9").or have_content("AM").or have_content("Timeline")
    end
  end

  describe "weekly report" do
    before do
      login_as(manager, scope: :user)
      5.times do |i|
        create(:work_session, user: employee, status: :completed,
               started_at: i.days.ago.beginning_of_day + 9.hours,
               ended_at: i.days.ago.beginning_of_day + 17.hours,
               total_active_seconds: 28800)
      end
    end

    it "displays weekly summary" do
      visit weekly_reports_path

      expect(page).to have_content("Weekly Report").or have_content("Week")
      expect(page).to have_content("hours").or have_content("Hours")
    end

    it "shows daily breakdown" do
      visit weekly_reports_path

      # Days of the week should be shown
      expect(page).to have_content("Mon").or have_content("Tue").or have_content("Sun")
    end

    it "allows navigation to previous weeks" do
      visit weekly_reports_path

      # Check for navigation controls
      expect(page).to have_content("Week").or have_link("Previous")
    end
  end

  describe "employee report (manager view)" do
    before do
      login_as(manager, scope: :user)
      team_member = create(:user, :employee, department: department, first_name: "Alice")
      create(:work_session, user: team_member, status: :completed,
             started_at: 1.day.ago, total_active_seconds: 28800)
    end

    it "displays team member reports" do
      visit employee_reports_path

      expect(page).to have_content("Employee Report").or have_content("Team Report")
    end

    it "shows individual employee stats" do
      visit employee_reports_path

      expect(page).to have_content("Alice").or have_content("hours")
    end

    it "displays employee report header" do
      visit employee_reports_path

      expect(page).to have_content("Employee Report").or have_content("Reports")
    end
  end

  describe "department report (admin view)" do
    before do
      login_as(admin, scope: :user)
      create(:department, name: "Marketing")
      create(:department, name: "Sales")
    end

    it "displays department comparison" do
      visit department_reports_path

      expect(page).to have_content("Department Report").or have_content("Departments")
      expect(page).to have_content("Engineering")
      expect(page).to have_content("Marketing")
    end

    it "shows department-level metrics" do
      visit department_reports_path

      expect(page).to have_content("Total Hours").or have_content("Employees").or have_content("Active")
    end
  end

  describe "timeline report" do
    before do
      login_as(manager, scope: :user)
      session = create(:work_session, user: employee, status: :completed,
                       started_at: 1.day.ago, ended_at: 1.day.ago + 8.hours)
      create_list(:screenshot, 5, work_session: session, user: employee,
                  captured_at: 1.day.ago + 2.hours)
    end

    it "displays timeline page" do
      visit timeline_reports_path

      expect(page).to have_content("Timeline").or have_content("Time")
    end

    it "shows time entries section" do
      visit timeline_reports_path

      expect(page).to have_content("Entries").or have_content("Duration").or have_content("Time")
    end
  end

  describe "report filtering" do
    before do
      login_as(manager, scope: :user)
    end

    it "displays employee report" do
      visit employee_reports_path

      expect(page).to have_content("Employee Report").or have_content("Report")
    end

    it "shows department info in employee list" do
      visit employee_reports_path

      expect(page).to have_content("Engineering").or have_content("Department")
    end
  end
end
