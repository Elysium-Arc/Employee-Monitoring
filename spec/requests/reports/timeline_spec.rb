# frozen_string_literal: true

require "rails_helper"

RSpec.describe "Reports::Timeline", type: :request do
  let(:department) { create(:department) }
  let(:admin) { create(:user, :admin) }
  let(:manager) { create(:user, :manager, department: department) }
  let(:employee) { create(:user, :employee, department: department) }
  let(:other_department_employee) { create(:user, :employee) }
  let(:project) { create(:project, department: department) }
  let(:task) { create(:task, project: project, user: employee) }

  before { department.update!(manager: manager) }

  describe "GET /reports/timeline" do
    context "as an admin" do
      before { login_as(admin, scope: :user) }

      it "returns successful response" do
        get timeline_reports_path
        expect(response).to have_http_status(:ok)
      end

      it "shows all time entries" do
        entry1 = create(:task_time_entry, :completed, user: employee, task: task)
        entry2 = create(:task_time_entry, :completed, user: other_department_employee, task: create(:task, user: other_department_employee))

        get timeline_reports_path
        expect(response.body).to include(entry1.display_title)
        expect(response.body).to include(entry2.display_title)
      end

      it "shows day view by default" do
        get timeline_reports_path
        expect(response.body).to include(Date.current.strftime("%A, %B %d, %Y"))
      end

      it "supports week view" do
        get timeline_reports_path, params: { view: "week" }
        expect(response.body).to include(Date.current.beginning_of_week.strftime("%b %d"))
        expect(response.body).to include(Date.current.end_of_week.strftime("%b %d"))
      end

      it "supports date navigation" do
        yesterday = Date.current - 1.day
        get timeline_reports_path, params: { date: yesterday.to_s }
        expect(response.body).to include(yesterday.strftime("%A, %B %d, %Y"))
      end

      it "displays stats correctly" do
        create(:task_time_entry, :completed, user: employee, task: task, started_at: 2.hours.ago, ended_at: Time.current)
        create(:task_time_entry, :completed, :without_task, user: employee, started_at: 4.hours.ago, ended_at: 2.hours.ago)

        get timeline_reports_path
        expect(response.body).to include("Task Entries")
        expect(response.body).to include("General Entries")
      end

      it "shows both task and general entries" do
        task_entry = create(:task_time_entry, :completed, user: employee, task: task)
        general_entry = create(:task_time_entry, :completed, :without_task, user: employee)

        get timeline_reports_path
        expect(response.body).to include(task_entry.display_title)
        expect(response.body).to include(general_entry.display_title)
      end
    end

    context "as a manager" do
      before { login_as(manager, scope: :user) }

      it "returns successful response" do
        get timeline_reports_path
        expect(response).to have_http_status(:ok)
      end

      it "shows team members' time entries" do
        team_entry = create(:task_time_entry, :completed, user: employee, task: task)

        get timeline_reports_path
        expect(response.body).to include(team_entry.display_title)
      end

      it "does not show other department's entries" do
        other_dept_entry = create(:task_time_entry, :completed, user: other_department_employee, task: create(:task, user: other_department_employee))

        get timeline_reports_path
        expect(response.body).not_to include(other_dept_entry.display_title)
      end
    end

    context "as an employee" do
      before { login_as(employee, scope: :user) }

      it "redirects to root" do
        get timeline_reports_path
        expect(response).to redirect_to(root_path)
      end
    end

    context "when not authenticated" do
      it "redirects to login" do
        get timeline_reports_path
        expect(response).to redirect_to(new_user_session_path)
      end
    end
  end
end
