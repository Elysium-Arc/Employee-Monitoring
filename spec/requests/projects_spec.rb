# frozen_string_literal: true

require "rails_helper"

RSpec.describe "Projects", type: :request do
  let(:department) { create(:department) }
  let(:admin) { create(:user, :admin) }
  let(:manager) { create(:user, :manager, department: department) }
  let(:employee) { create(:user, :employee, department: department) }
  let(:project) { create(:project, department: department) }

  before { department.update!(manager: manager) }

  describe "GET /projects" do
    context "as an admin" do
      before { login_as(admin, scope: :user) }

      it "returns successful response" do
        get projects_path
        expect(response).to have_http_status(:ok)
      end

      it "lists all projects" do
        project
        get projects_path
        expect(response.body).to include(project.name)
      end

      it "filters by status" do
        active_project = create(:project, :active, department: department)
        completed_project = create(:project, :completed, department: department)
        get projects_path, params: { status: "active" }
        expect(response.body).to include(active_project.name)
        expect(response.body).not_to include(completed_project.name)
      end

      it "filters by department" do
        project # ensure project exists
        other_dept = create(:department)
        create(:project, department: other_dept)
        get projects_path, params: { department_id: department.id }
        expect(response).to have_http_status(:ok)
      end
    end

    context "as a manager" do
      before { login_as(manager, scope: :user) }

      it "returns successful response" do
        get projects_path
        expect(response).to have_http_status(:ok)
      end
    end

    context "as an employee" do
      before { login_as(employee, scope: :user) }

      it "returns successful response" do
        get projects_path
        expect(response).to have_http_status(:ok)
      end
    end
  end

  describe "GET /projects/:id" do
    context "as an admin" do
      before { login_as(admin, scope: :user) }

      it "shows project details" do
        get project_path(project)
        expect(response).to have_http_status(:ok)
        expect(response.body).to include(project.name)
      end

      it "shows project tasks" do
        task = create(:task, project: project, user: employee)
        get project_path(project)
        expect(response.body).to include(task.title)
      end
    end

    context "as an employee" do
      before { login_as(employee, scope: :user) }

      it "shows project details" do
        get project_path(project)
        expect(response).to have_http_status(:ok)
      end
    end
  end

  describe "GET /projects/new" do
    context "as an admin" do
      before { login_as(admin, scope: :user) }

      it "renders new project form" do
        get new_project_path
        expect(response).to have_http_status(:ok)
      end
    end

    context "as a manager" do
      before { login_as(manager, scope: :user) }

      it "renders new project form" do
        get new_project_path
        expect(response).to have_http_status(:ok)
      end
    end
  end

  describe "POST /projects" do
    let(:valid_params) do
      { project: { name: "New Project", description: "Test project", department_id: department.id } }
    end

    context "as an admin" do
      before { login_as(admin, scope: :user) }

      it "creates a new project" do
        expect {
          post projects_path, params: valid_params
        }.to change(Project, :count).by(1)
      end

      it "redirects to the created project" do
        post projects_path, params: valid_params
        expect(response).to redirect_to(Project.last)
      end

      context "with invalid params" do
        it "renders new form with errors" do
          post projects_path, params: { project: { name: "" } }
          expect(response).to have_http_status(:unprocessable_entity)
        end
      end
    end

    context "as a manager" do
      before { login_as(manager, scope: :user) }

      it "creates a new project" do
        expect {
          post projects_path, params: valid_params
        }.to change(Project, :count).by(1)
      end
    end
  end

  describe "GET /projects/:id/edit" do
    context "as an admin" do
      before { login_as(admin, scope: :user) }

      it "renders edit form" do
        get edit_project_path(project)
        expect(response).to have_http_status(:ok)
      end
    end
  end

  describe "PATCH /projects/:id" do
    context "as an admin" do
      before { login_as(admin, scope: :user) }

      it "updates the project" do
        patch project_path(project), params: { project: { name: "Updated Name" } }
        expect(project.reload.name).to eq("Updated Name")
      end

      it "redirects to the project" do
        patch project_path(project), params: { project: { name: "Updated" } }
        expect(response).to redirect_to(project)
      end

      context "with invalid params" do
        it "renders edit form with errors" do
          patch project_path(project), params: { project: { name: "" } }
          expect(response).to have_http_status(:unprocessable_entity)
        end
      end
    end
  end

  describe "DELETE /projects/:id" do
    context "as an admin" do
      before { login_as(admin, scope: :user) }

      it "deletes the project" do
        project
        expect {
          delete project_path(project)
        }.to change(Project, :count).by(-1)
      end

      it "redirects to projects index" do
        delete project_path(project)
        expect(response).to redirect_to(projects_url)
      end
    end

    context "as a manager" do
      before { login_as(manager, scope: :user) }

      it "deletes the project" do
        project
        expect {
          delete project_path(project)
        }.to change(Project, :count).by(-1)
      end
    end
  end
end
