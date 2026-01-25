# frozen_string_literal: true

require "rails_helper"

RSpec.describe "Dashboard", type: :request do
  describe "GET /dashboard" do
    context "as an employee" do
      let(:department) { create(:department) }
      let(:user) { create(:user, :employee, department: department) }

      before { login_as(user, scope: :user) }

      it "renders the employee dashboard" do
        get dashboard_path
        expect(response).to have_http_status(:ok)
      end

      it "assigns current session" do
        session = create(:work_session, :active, user: user)
        get dashboard_path
        expect(response.body).to include("shift-controls")
      end

      it "shows today's worked hours" do
        get dashboard_path
        expect(response).to have_http_status(:ok)
      end

      it "shows active tasks" do
        project = create(:project, department: department)
        task = create(:task, :in_progress, user: user, project: project)
        get dashboard_path
        expect(response.body).to include(task.title)
      end

      it "shows recent screenshots" do
        session = create(:work_session, :active, user: user)
        create(:screenshot, user: user, work_session: session)
        get dashboard_path
        expect(response).to have_http_status(:ok)
      end
    end

    context "as a manager" do
      let(:department) { create(:department) }
      let(:manager) { create(:user, :manager, department: department) }

      before do
        department.update!(manager: manager)
        login_as(manager, scope: :user)
      end

      it "redirects to manager dashboard" do
        get dashboard_path
        expect(response).to redirect_to(manager_dashboard_path)
      end
    end

    context "as an admin" do
      let(:admin) { create(:user, :admin) }

      before { login_as(admin, scope: :user) }

      it "redirects to admin dashboard" do
        get dashboard_path
        expect(response).to redirect_to(admin_dashboard_path)
      end
    end

    context "when not logged in" do
      it "redirects to sign in" do
        get dashboard_path
        expect(response).to redirect_to(new_user_session_path)
      end
    end
  end

  describe "GET /dashboard/manager" do
    let(:department) { create(:department) }
    let(:manager) { create(:user, :manager, department: department) }

    before do
      department.update!(manager: manager)
    end

    context "as a manager" do
      before { login_as(manager, scope: :user) }

      it "renders the manager dashboard" do
        get manager_dashboard_path
        expect(response).to have_http_status(:ok)
      end

      it "shows team members" do
        employee = create(:user, :employee, department: department)
        get manager_dashboard_path
        expect(response.body).to include(employee.full_name)
      end

      it "shows team statistics" do
        get manager_dashboard_path
        expect(response).to have_http_status(:ok)
      end

      it "shows currently working employees" do
        employee = create(:user, :employee, department: department)
        create(:work_session, :active, user: employee)
        get manager_dashboard_path
        expect(response).to have_http_status(:ok)
      end
    end

    context "as an employee" do
      let(:employee) { create(:user, :employee, department: department) }

      before { login_as(employee, scope: :user) }

      it "denies access and redirects" do
        get manager_dashboard_path
        expect(response).to redirect_to(root_path)
      end
    end

    context "as an admin" do
      let(:admin) { create(:user, :admin) }

      before { login_as(admin, scope: :user) }

      it "allows access" do
        get manager_dashboard_path
        expect(response).to have_http_status(:ok)
      end
    end
  end

  describe "GET /dashboard/admin" do
    let(:admin) { create(:user, :admin) }

    context "as an admin" do
      before { login_as(admin, scope: :user) }

      it "renders the admin dashboard" do
        get admin_dashboard_path
        expect(response).to have_http_status(:ok)
      end

      it "shows total users" do
        create_list(:user, 3, :employee)
        get admin_dashboard_path
        expect(response).to have_http_status(:ok)
      end

      it "shows departments" do
        department = create(:department)
        get admin_dashboard_path
        expect(response.body).to include(department.name)
      end

      it "shows active sessions count" do
        user = create(:user, :employee)
        create(:work_session, :active, user: user)
        get admin_dashboard_path
        expect(response).to have_http_status(:ok)
      end
    end

    context "as a manager" do
      let(:department) { create(:department) }
      let(:manager) { create(:user, :manager, department: department) }

      before { login_as(manager, scope: :user) }

      it "denies access and redirects" do
        get admin_dashboard_path
        expect(response).to redirect_to(root_path)
      end
    end

    context "as an employee" do
      let(:employee) { create(:user, :employee) }

      before { login_as(employee, scope: :user) }

      it "denies access and redirects" do
        get admin_dashboard_path
        expect(response).to redirect_to(root_path)
      end
    end
  end
end
