# frozen_string_literal: true

require "rails_helper"

RSpec.describe "Users", type: :request do
  let(:department) { create(:department) }
  let(:admin) { create(:user, :admin) }
  let(:manager) { create(:user, :manager, department: department) }
  let(:employee) { create(:user, :employee, department: department) }

  before { department.update!(manager: manager) }

  describe "GET /users" do
    context "as an admin" do
      before { login_as(admin, scope: :user) }

      it "returns successful response" do
        get users_path
        expect(response).to have_http_status(:ok)
      end

      it "lists all users" do
        employee
        get users_path
        expect(response.body).to include(employee.full_name)
      end

      it "filters by department" do
        employee
        other_dept = create(:department)
        other_user = create(:user, :employee, department: other_dept)
        get users_path, params: { department_id: department.id }
        expect(response.body).to include(employee.full_name)
        expect(response.body).not_to include(other_user.full_name)
      end

      it "filters by role" do
        employee
        get users_path, params: { role: "employee" }
        expect(response.body).to include(employee.full_name)
      end

      it "filters by active status" do
        employee # ensure employee exists
        create(:user, :employee, :inactive)
        get users_path, params: { active: "true" }
        expect(response).to have_http_status(:ok)
      end

      it "searches by name" do
        employee.update!(first_name: "UniqueSearchName")
        get users_path, params: { search: "UniqueSearch" }
        expect(response.body).to include("UniqueSearchName")
      end

      it "searches by email" do
        employee.update!(email: "uniqueemail@test.com")
        get users_path, params: { search: "uniqueemail" }
        expect(response.body).to include(employee.full_name)
      end
    end

    context "as a manager" do
      before { login_as(manager, scope: :user) }

      it "returns successful response" do
        get users_path
        expect(response).to have_http_status(:ok)
      end
    end

    context "as an employee" do
      before { login_as(employee, scope: :user) }

      it "denies access" do
        get users_path
        expect(response).to redirect_to(root_path)
      end
    end
  end

  describe "GET /users/:id" do
    context "as an admin" do
      before { login_as(admin, scope: :user) }

      it "shows user details" do
        get user_path(employee)
        expect(response).to have_http_status(:ok)
        expect(response.body).to include(employee.full_name)
      end

      it "shows current session if working" do
        create(:work_session, :active, user: employee)
        get user_path(employee)
        expect(response).to have_http_status(:ok)
      end

      it "shows recent sessions" do
        create(:work_session, :completed, user: employee)
        get user_path(employee)
        expect(response).to have_http_status(:ok)
      end

      it "shows active tasks" do
        project = create(:project, department: department)
        create(:task, :in_progress, user: employee, project: project)
        get user_path(employee)
        expect(response).to have_http_status(:ok)
      end
    end

    context "as the user themselves" do
      before { login_as(employee, scope: :user) }

      it "shows own profile" do
        get user_path(employee)
        expect(response).to have_http_status(:ok)
      end
    end

    context "as another employee" do
      let(:other_employee) { create(:user, :employee, department: department) }

      before { login_as(other_employee, scope: :user) }

      it "denies access and redirects" do
        get user_path(employee)
        expect(response).to redirect_to(root_path)
      end
    end

    context "as a manager of the same department" do
      before { login_as(manager, scope: :user) }

      it "shows team member profile" do
        get user_path(employee)
        expect(response).to have_http_status(:ok)
      end
    end
  end

  describe "GET /users/:id/edit" do
    context "as an admin" do
      before { login_as(admin, scope: :user) }

      it "renders edit form" do
        get edit_user_path(employee)
        expect(response).to have_http_status(:ok)
      end
    end

    context "as a manager" do
      before { login_as(manager, scope: :user) }

      it "cannot edit team member - only admin or self" do
        get edit_user_path(employee)
        expect(response).to redirect_to(root_path)
      end
    end
  end

  describe "PATCH /users/:id" do
    context "as an admin" do
      before { login_as(admin, scope: :user) }

      it "updates the user" do
        patch user_path(employee), params: { user: { first_name: "UpdatedName" } }
        expect(employee.reload.first_name).to eq("UpdatedName")
      end

      it "can update role" do
        patch user_path(employee), params: { user: { role: "manager" } }
        expect(employee.reload.role).to eq("manager")
      end

      it "can update active status" do
        patch user_path(employee), params: { user: { active: false } }
        expect(employee.reload.active).to be false
      end

      it "can update department" do
        other_dept = create(:department)
        patch user_path(employee), params: { user: { department_id: other_dept.id } }
        expect(employee.reload.department).to eq(other_dept)
      end

      it "redirects to the user" do
        patch user_path(employee), params: { user: { first_name: "Test" } }
        expect(response).to redirect_to(employee)
      end

      context "with invalid params" do
        it "renders edit form with errors" do
          patch user_path(employee), params: { user: { first_name: "" } }
          expect(response).to have_http_status(:unprocessable_entity)
        end
      end
    end

    context "as a manager" do
      before { login_as(manager, scope: :user) }

      it "cannot update team member - only admin or self can update" do
        patch user_path(employee), params: { user: { first_name: "NewName" } }
        expect(response).to redirect_to(root_path)
      end
    end
  end

  describe "GET /users/:id/activity" do
    context "as an admin" do
      before { login_as(admin, scope: :user) }

      it "shows user activity" do
        get activity_user_path(employee)
        expect(response).to have_http_status(:ok)
      end

      it "shows work sessions" do
        create(:work_session, :completed, user: employee)
        get activity_user_path(employee)
        expect(response).to have_http_status(:ok)
      end

      it "filters by date range" do
        get activity_user_path(employee), params: {
          start_date: 1.week.ago.to_date.to_s,
          end_date: Date.current.to_s
        }
        expect(response).to have_http_status(:ok)
      end
    end

    context "as a manager" do
      before { login_as(manager, scope: :user) }

      it "shows team member activity" do
        get activity_user_path(employee)
        expect(response).to have_http_status(:ok)
      end
    end

    context "as another employee" do
      let(:other_employee) { create(:user, :employee, department: department) }

      before { login_as(other_employee, scope: :user) }

      it "denies access and redirects" do
        get activity_user_path(employee)
        expect(response).to redirect_to(root_path)
      end
    end
  end

  describe "GET /users/:id/screenshots" do
    context "as an admin" do
      before { login_as(admin, scope: :user) }

      it "shows user screenshots" do
        get screenshots_user_path(employee)
        expect(response).to have_http_status(:ok)
      end

      it "shows screenshots list" do
        session = create(:work_session, :active, user: employee)
        create(:screenshot, user: employee, work_session: session)
        get screenshots_user_path(employee)
        expect(response).to have_http_status(:ok)
      end

      it "filters by date" do
        get screenshots_user_path(employee), params: { date: Date.current.to_s }
        expect(response).to have_http_status(:ok)
      end
    end

    context "as a manager" do
      before { login_as(manager, scope: :user) }

      it "shows team member screenshots" do
        get screenshots_user_path(employee)
        expect(response).to have_http_status(:ok)
      end
    end
  end

  describe "POST /users/:id/toggle_active" do
    context "as an admin" do
      before { login_as(admin, scope: :user) }

      it "deactivates an active user" do
        post toggle_active_user_path(employee)
        expect(employee.reload.active).to be false
      end

      it "activates an inactive user" do
        employee.update!(active: false)
        post toggle_active_user_path(employee)
        expect(employee.reload.active).to be true
      end

      it "redirects to the user" do
        post toggle_active_user_path(employee)
        expect(response).to redirect_to(employee)
      end

      it "shows appropriate message for deactivation" do
        post toggle_active_user_path(employee)
        expect(flash[:notice]).to include("deactivated")
      end

      it "shows appropriate message for activation" do
        employee.update!(active: false)
        post toggle_active_user_path(employee)
        expect(flash[:notice]).to include("activated")
      end
    end

    context "as a manager" do
      before { login_as(manager, scope: :user) }

      it "cannot toggle team member status - admin only" do
        post toggle_active_user_path(employee)
        expect(response).to redirect_to(root_path)
      end
    end

    context "as an employee" do
      before { login_as(employee, scope: :user) }

      it "denies access" do
        post toggle_active_user_path(employee)
        expect(response).to redirect_to(root_path)
      end
    end
  end
end
