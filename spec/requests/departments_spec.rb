# frozen_string_literal: true

require "rails_helper"

RSpec.describe "Departments", type: :request do
  let(:admin) { create(:user, :admin) }
  let(:department) { create(:department) }

  describe "GET /departments" do
    context "as an admin" do
      before { login_as(admin, scope: :user) }

      it "returns successful response" do
        get departments_path
        expect(response).to have_http_status(:ok)
      end

      it "lists all departments" do
        department
        get departments_path
        expect(response.body).to include(department.name)
      end
    end

    context "as a manager" do
      let(:manager_dept) { create(:department) }
      let(:manager) { create(:user, :manager, department: manager_dept) }

      before { login_as(manager, scope: :user) }

      it "returns successful response" do
        get departments_path
        expect(response).to have_http_status(:ok)
      end
    end

    context "as an employee" do
      let(:employee) { create(:user, :employee, department: department) }

      before { login_as(employee, scope: :user) }

      it "denies access and redirects" do
        get departments_path
        expect(response).to redirect_to(root_path)
      end
    end
  end

  describe "GET /departments/:id" do
    context "as an admin" do
      before { login_as(admin, scope: :user) }

      it "shows department details" do
        get department_path(department)
        expect(response).to have_http_status(:ok)
        expect(response.body).to include(department.name)
      end

      it "shows employees in department" do
        employee = create(:user, :employee, department: department)
        get department_path(department)
        expect(response.body).to include(employee.full_name)
      end

      it "shows projects in department" do
        create(:project, department: department)
        get department_path(department)
        expect(response).to have_http_status(:ok)
      end
    end

    context "as an employee in the department" do
      let(:employee) { create(:user, :employee, department: department) }

      before { login_as(employee, scope: :user) }

      it "shows department details" do
        get department_path(department)
        expect(response).to have_http_status(:ok)
      end
    end
  end

  describe "GET /departments/new" do
    context "as an admin" do
      before { login_as(admin, scope: :user) }

      it "renders new department form" do
        get new_department_path
        expect(response).to have_http_status(:ok)
      end
    end

    context "as a manager" do
      let(:manager) { create(:user, :manager, department: department) }

      before { login_as(manager, scope: :user) }

      it "denies access" do
        get new_department_path
        expect(response).to redirect_to(root_path)
      end
    end
  end

  describe "POST /departments" do
    context "as an admin" do
      before { login_as(admin, scope: :user) }

      it "creates a new department" do
        expect {
          post departments_path, params: { department: { name: "New Department", description: "Test" } }
        }.to change(Department, :count).by(1)
      end

      it "redirects to the created department" do
        post departments_path, params: { department: { name: "New Department" } }
        expect(response).to redirect_to(Department.last)
      end

      context "with invalid params" do
        it "renders new form with errors" do
          post departments_path, params: { department: { name: "" } }
          expect(response).to have_http_status(:unprocessable_entity)
        end
      end

      context "with manager assignment" do
        let(:manager) { create(:user, :manager) }

        it "assigns a manager" do
          post departments_path, params: { department: { name: "New Dept", manager_id: manager.id } }
          expect(Department.last.manager).to eq(manager)
        end
      end
    end

    context "as a non-admin" do
      let(:employee) { create(:user, :employee) }

      before { login_as(employee, scope: :user) }

      it "denies access" do
        post departments_path, params: { department: { name: "Test" } }
        expect(response).to redirect_to(root_path)
      end
    end
  end

  describe "GET /departments/:id/edit" do
    context "as an admin" do
      before { login_as(admin, scope: :user) }

      it "renders edit form" do
        get edit_department_path(department)
        expect(response).to have_http_status(:ok)
      end
    end
  end

  describe "PATCH /departments/:id" do
    context "as an admin" do
      before { login_as(admin, scope: :user) }

      it "updates the department" do
        patch department_path(department), params: { department: { name: "Updated Name" } }
        expect(department.reload.name).to eq("Updated Name")
      end

      it "redirects to the department" do
        patch department_path(department), params: { department: { name: "Updated" } }
        expect(response).to redirect_to(department)
      end

      context "with invalid params" do
        it "renders edit form with errors" do
          patch department_path(department), params: { department: { name: "" } }
          expect(response).to have_http_status(:unprocessable_entity)
        end
      end
    end
  end

  describe "DELETE /departments/:id" do
    context "as an admin" do
      before { login_as(admin, scope: :user) }

      context "with no employees" do
        it "deletes the department" do
          department
          expect {
            delete department_path(department)
          }.to change(Department, :count).by(-1)
        end

        it "redirects to departments index" do
          delete department_path(department)
          expect(response).to redirect_to(departments_url)
        end
      end

      context "with employees" do
        before { create(:user, :employee, department: department) }

        it "does not delete the department" do
          expect {
            delete department_path(department)
          }.not_to change(Department, :count)
        end

        it "shows an error message" do
          delete department_path(department)
          expect(flash[:alert]).to include("Cannot delete")
        end
      end
    end
  end
end
