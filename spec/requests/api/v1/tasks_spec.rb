# frozen_string_literal: true

require "rails_helper"

RSpec.describe "Api::V1::Tasks", type: :request do
  let(:user) { create(:user) }
  let(:token) { user.generate_agent_token!(device_name: "Test") }

  describe "GET /api/v1/tasks" do
    context "with assigned tasks" do
      let!(:pending_task) { create(:task, :pending, user: user, title: "Pending Task") }
      let!(:in_progress_task) { create(:task, :in_progress, user: user, title: "In Progress Task") }
      let!(:completed_task) { create(:task, :completed, user: user, title: "Completed Task") }
      let!(:other_user_task) { create(:task, :pending, user: create(:user), title: "Other User Task") }

      it "returns active tasks for the user" do
        get "/api/v1/tasks", headers: auth_headers(token)

        expect(response).to have_http_status(:ok)
        expect(json_response[:success]).to be true
        expect(json_response[:tasks].length).to eq(2)

        task_titles = json_response[:tasks].map { |t| t[:title] }
        expect(task_titles).to include("Pending Task", "In Progress Task")
        expect(task_titles).not_to include("Completed Task", "Other User Task")
      end

      it "includes task details" do
        get "/api/v1/tasks", headers: auth_headers(token)

        task = json_response[:tasks].first
        expect(task[:id]).to be_present
        expect(task[:title]).to be_present
        expect(task[:status]).to be_present
        expect(task[:priority]).to be_present
      end
    end

    context "without tasks" do
      it "returns empty array" do
        get "/api/v1/tasks", headers: auth_headers(token)

        expect(response).to have_http_status(:ok)
        expect(json_response[:tasks]).to eq([])
      end
    end

    context "with currently tracking task" do
      let!(:work_session) { create(:work_session, :active, user: user) }
      let!(:task) { create(:task, :in_progress, user: user) }
      let!(:time_entry) { create(:task_time_entry, task: task, user: user, work_session: work_session, started_at: Time.current, ended_at: nil) }

      it "includes currently tracking info" do
        get "/api/v1/tasks", headers: auth_headers(token)

        expect(json_response[:currently_tracking]).to eq(task.id)
      end
    end

    context "without authentication" do
      it "returns unauthorized" do
        get "/api/v1/tasks"

        expect(response).to have_http_status(:unauthorized)
      end
    end
  end

  describe "POST /api/v1/tasks/:id/start" do
    let!(:work_session) { create(:work_session, :active, user: user) }
    let!(:task) { create(:task, :pending, user: user) }

    context "with valid task and active session" do
      it "starts tracking the task" do
        post "/api/v1/tasks/#{task.id}/start", headers: auth_headers(token)

        expect(response).to have_http_status(:ok)
        expect(json_response[:success]).to be true
        expect(json_response[:message]).to eq("Started tracking task")
      end

      it "creates a time entry" do
        expect {
          post "/api/v1/tasks/#{task.id}/start", headers: auth_headers(token)
        }.to change(TaskTimeEntry, :count).by(1)

        entry = TaskTimeEntry.last
        expect(entry.task).to eq(task)
        expect(entry.user).to eq(user)
        expect(entry.ended_at).to be_nil
      end

      it "creates activity log" do
        expect {
          post "/api/v1/tasks/#{task.id}/start", headers: auth_headers(token)
        }.to change(ActivityLog, :count).by(1)

        expect(ActivityLog.last.activity_type).to eq("task_start")
      end
    end

    context "without active work session" do
      before { work_session.destroy }

      it "returns error" do
        post "/api/v1/tasks/#{task.id}/start", headers: auth_headers(token)

        expect(response).to have_http_status(:unprocessable_entity)
        expect(json_response[:error]).to include("active work session")
      end
    end

    context "with another task already tracking" do
      let!(:other_task) { create(:task, :in_progress, user: user) }
      let!(:existing_entry) { create(:task_time_entry, task: other_task, user: user, work_session: work_session, ended_at: nil) }

      it "returns conflict error" do
        post "/api/v1/tasks/#{task.id}/start", headers: auth_headers(token)

        expect(response).to have_http_status(:conflict)
        expect(json_response[:error]).to include("already tracking")
      end
    end

    context "with task not assigned to user" do
      let!(:other_task) { create(:task, :pending, user: create(:user)) }

      it "returns forbidden" do
        post "/api/v1/tasks/#{other_task.id}/start", headers: auth_headers(token)

        expect(response).to have_http_status(:forbidden)
        expect(json_response[:error]).to include("assigned to you")
      end
    end
  end

  describe "POST /api/v1/tasks/:id/stop" do
    let!(:work_session) { create(:work_session, :active, user: user) }
    let!(:task) { create(:task, :in_progress, user: user) }
    let!(:time_entry) { create(:task_time_entry, task: task, user: user, work_session: work_session, ended_at: nil) }

    context "when tracking the task" do
      it "stops tracking" do
        post "/api/v1/tasks/#{task.id}/stop", headers: auth_headers(token)

        expect(response).to have_http_status(:ok)
        expect(json_response[:success]).to be true
        expect(json_response[:message]).to eq("Stopped tracking task")
      end

      it "sets end time on time entry" do
        post "/api/v1/tasks/#{task.id}/stop", headers: auth_headers(token)

        expect(time_entry.reload.ended_at).to be_present
      end

      it "creates activity log" do
        expect {
          post "/api/v1/tasks/#{task.id}/stop", headers: auth_headers(token)
        }.to change(ActivityLog, :count).by(1)

        expect(ActivityLog.last.activity_type).to eq("task_stop")
      end
    end

    context "when not tracking the task" do
      before { time_entry.update!(ended_at: Time.current) }

      it "returns not found error" do
        post "/api/v1/tasks/#{task.id}/stop", headers: auth_headers(token)

        expect(response).to have_http_status(:not_found)
        expect(json_response[:error]).to include("not being tracked")
      end
    end
  end
end
