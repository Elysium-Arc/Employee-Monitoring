# frozen_string_literal: true

require "rails_helper"

RSpec.describe "Tasks", type: :request do
  let(:department) { create(:department) }
  let(:admin) { create(:user, :admin) }
  let(:manager) { create(:user, :manager, department: department) }
  let(:employee) { create(:user, :employee, department: department) }
  let(:project) { create(:project, department: department) }
  let(:task) { create(:task, project: project, user: employee) }

  before { department.update!(manager: manager) }

  describe "GET /tasks" do
    context "as an admin" do
      before { login_as(admin, scope: :user) }

      it "returns successful response" do
        get tasks_path
        expect(response).to have_http_status(:ok)
      end

      it "lists all tasks" do
        task
        get tasks_path
        expect(response.body).to include(task.title)
      end

      it "filters by status" do
        pending_task = create(:task, :pending, project: project)
        completed_task = create(:task, :completed, project: project)
        get tasks_path, params: { status: "pending" }
        expect(response.body).to include(pending_task.title)
        expect(response.body).not_to include(completed_task.title)
      end

      it "filters by priority" do
        high_task = create(:task, :high_priority, project: project)
        normal_task = create(:task, project: project, priority: :low)
        get tasks_path, params: { priority: "high" }
        expect(response.body).to include(high_task.title)
        expect(response.body).not_to include(normal_task.title)
      end

      it "filters by project" do
        task # ensure task exists for this project
        other_project = create(:project)
        create(:task, project: other_project)
        get tasks_path, params: { project_id: project.id }
        expect(response).to have_http_status(:ok)
      end
    end

    context "as an employee" do
      before { login_as(employee, scope: :user) }

      it "shows tasks assigned to the employee" do
        task
        get tasks_path
        expect(response.body).to include(task.title)
      end
    end
  end

  describe "GET /tasks/:id" do
    context "as an admin" do
      before { login_as(admin, scope: :user) }

      it "shows task details" do
        get task_path(task)
        expect(response).to have_http_status(:ok)
        expect(response.body).to include(task.title)
      end

      it "shows time entries" do
        get task_path(task)
        expect(response).to have_http_status(:ok)
      end
    end

    context "as the assigned employee" do
      before { login_as(employee, scope: :user) }

      it "shows task details" do
        get task_path(task)
        expect(response).to have_http_status(:ok)
      end
    end
  end

  describe "GET /tasks/new" do
    context "as an admin" do
      before { login_as(admin, scope: :user) }

      it "renders new task form" do
        get new_task_path
        expect(response).to have_http_status(:ok)
      end

      it "pre-fills project_id from params" do
        get new_task_path, params: { project_id: project.id }
        expect(response).to have_http_status(:ok)
      end
    end
  end

  describe "POST /tasks" do
    let(:valid_params) do
      { task: { title: "New Task", description: "Test task", project_id: project.id, priority: "medium" } }
    end

    context "as an admin" do
      before { login_as(admin, scope: :user) }

      it "creates a new task" do
        expect {
          post tasks_path, params: valid_params
        }.to change(Task, :count).by(1)
      end

      it "redirects to the created task" do
        post tasks_path, params: valid_params
        expect(response).to redirect_to(Task.last)
      end

      context "with user assignment" do
        it "assigns to a user" do
          post tasks_path, params: valid_params.deep_merge(task: { user_id: employee.id })
          expect(Task.last.user).to eq(employee)
        end
      end

      context "with invalid params" do
        it "renders new form with errors" do
          post tasks_path, params: { task: { title: "" } }
          expect(response).to have_http_status(:unprocessable_entity)
        end
      end
    end

    context "as a manager" do
      before { login_as(manager, scope: :user) }

      it "creates a new task" do
        expect {
          post tasks_path, params: valid_params
        }.to change(Task, :count).by(1)
      end
    end
  end

  describe "GET /tasks/:id/edit" do
    context "as an admin" do
      before { login_as(admin, scope: :user) }

      it "renders edit form" do
        get edit_task_path(task)
        expect(response).to have_http_status(:ok)
      end
    end
  end

  describe "PATCH /tasks/:id" do
    context "as an admin" do
      before { login_as(admin, scope: :user) }

      it "updates the task" do
        patch task_path(task), params: { task: { title: "Updated Title" } }
        expect(task.reload.title).to eq("Updated Title")
      end

      it "redirects to the task" do
        patch task_path(task), params: { task: { title: "Updated" } }
        expect(response).to redirect_to(task)
      end

      context "with invalid params" do
        it "renders edit form with errors" do
          patch task_path(task), params: { task: { title: "" } }
          expect(response).to have_http_status(:unprocessable_entity)
        end
      end
    end
  end

  describe "DELETE /tasks/:id" do
    context "as an admin" do
      before { login_as(admin, scope: :user) }

      it "deletes the task" do
        task
        expect {
          delete task_path(task)
        }.to change(Task, :count).by(-1)
      end

      it "redirects to tasks index" do
        delete task_path(task)
        expect(response).to redirect_to(tasks_url)
      end
    end
  end

  describe "POST /tasks/:id/start_tracking" do
    context "as the assigned employee with active session" do
      before do
        login_as(employee, scope: :user)
        create(:work_session, :active, user: employee)
      end

      it "starts tracking the task" do
        post start_tracking_task_path(task)
        expect(response).to redirect_to(dashboard_path)
        expect(flash[:notice]).to include("Started tracking")
      end
    end

    context "without an active work session" do
      before { login_as(employee, scope: :user) }

      it "shows an error" do
        post start_tracking_task_path(task)
        expect(response).to redirect_to(task)
        expect(flash[:alert]).to include("active work session")
      end
    end

    context "when already tracking another task" do
      before do
        login_as(employee, scope: :user)
        session = create(:work_session, :active, user: employee)
        other_task = create(:task, project: project, user: employee)
        create(:task_time_entry, task: other_task, user: employee, work_session: session, ended_at: nil)
      end

      it "shows an error" do
        post start_tracking_task_path(task)
        expect(response).to redirect_to(task)
        expect(flash[:alert]).to include("already tracking")
      end
    end
  end

  describe "POST /tasks/:id/stop_tracking" do
    context "when tracking the task" do
      before do
        login_as(employee, scope: :user)
        session = create(:work_session, :active, user: employee)
        create(:task_time_entry, task: task, user: employee, work_session: session, ended_at: nil)
      end

      it "stops tracking the task" do
        post stop_tracking_task_path(task)
        expect(response).to redirect_to(dashboard_path)
        expect(flash[:notice]).to include("Stopped tracking")
      end
    end

    context "when not tracking the task" do
      before { login_as(employee, scope: :user) }

      it "shows an error" do
        post stop_tracking_task_path(task)
        expect(response).to redirect_to(task)
        expect(flash[:alert]).to include("not being tracked")
      end
    end
  end

  describe "POST /tasks/:id/complete" do
    context "as an admin" do
      before { login_as(admin, scope: :user) }

      it "marks the task as completed" do
        post complete_task_path(task)
        expect(task.reload.status).to eq("completed")
      end

      it "redirects to the task" do
        post complete_task_path(task)
        expect(response).to redirect_to(task)
      end
    end

    context "as the assigned employee" do
      before { login_as(employee, scope: :user) }

      it "marks the task as completed" do
        post complete_task_path(task)
        expect(task.reload.status).to eq("completed")
      end
    end
  end

  describe "POST /tasks/:id/assign" do
    let(:other_employee) { create(:user, :employee, department: department) }

    context "as an admin" do
      before { login_as(admin, scope: :user) }

      it "assigns the task to a user" do
        post assign_task_path(task), params: { user_id: other_employee.id }
        expect(task.reload.user).to eq(other_employee)
      end

      it "redirects to the task" do
        post assign_task_path(task), params: { user_id: other_employee.id }
        expect(response).to redirect_to(task)
      end
    end

    context "as a manager" do
      before { login_as(manager, scope: :user) }

      it "assigns the task to a user" do
        post assign_task_path(task), params: { user_id: other_employee.id }
        expect(task.reload.user).to eq(other_employee)
      end
    end
  end
end
