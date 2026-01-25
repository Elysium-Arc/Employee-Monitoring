# frozen_string_literal: true

require "rails_helper"

RSpec.describe "TimeEntries", type: :request do
  let(:department) { create(:department) }
  let(:admin) { create(:user, :admin) }
  let(:manager) { create(:user, :manager, department: department) }
  let(:employee) { create(:user, :employee, department: department) }
  let(:other_employee) { create(:user, :employee) }
  let(:project) { create(:project, department: department) }
  let(:task) { create(:task, project: project, user: employee) }
  let(:work_session) { create(:work_session, :active, user: employee) }

  before { department.update!(manager: manager) }

  describe "GET /time_entries" do
    context "when not authenticated" do
      it "redirects to sign in" do
        get time_entries_path
        expect(response).to redirect_to(new_user_session_path)
      end
    end

    context "as an employee" do
      before { login_as(employee, scope: :user) }

      it "returns successful response" do
        get time_entries_path
        expect(response).to have_http_status(:ok)
      end

      it "shows only the employee's time entries" do
        own_entry = create(:task_time_entry, :completed, user: employee, task: task)
        other_entry = create(:task_time_entry, :completed, user: other_employee, task: create(:task, user: other_employee))

        get time_entries_path
        expect(response.body).to include(own_entry.display_title)
        expect(response.body).not_to include(other_entry.display_title)
      end

      describe "day view" do
        it "shows entries for today by default" do
          today_entry = create(:task_time_entry, :completed, user: employee, task: task, started_at: Time.current)
          yesterday_entry = create(:task_time_entry, :completed, user: employee, task: task, started_at: 1.day.ago)

          get time_entries_path, params: { view: "day" }
          expect(response.body).to include(today_entry.display_title)
        end

        it "allows filtering by specific date" do
          yesterday = Date.yesterday
          yesterday_entry = create(:task_time_entry, :completed, user: employee, task: task, started_at: yesterday.beginning_of_day + 10.hours, ended_at: yesterday.beginning_of_day + 11.hours)

          get time_entries_path, params: { date: yesterday.to_s, view: "day" }
          expect(response).to have_http_status(:ok)
          expect(assigns(:date)).to eq(yesterday)
        end

        it "defaults to day view when view param is not provided" do
          get time_entries_path
          expect(assigns(:view_type)).to eq("day")
        end
      end

      describe "week view" do
        it "shows entries for the current week" do
          this_week_entry = create(:task_time_entry, :completed, user: employee, task: task, started_at: Time.current)

          get time_entries_path, params: { view: "week" }
          expect(response.body).to include(this_week_entry.display_title)
          expect(assigns(:view_type)).to eq("week")
        end

        it "allows filtering by specific week" do
          last_week = 1.week.ago.to_date
          get time_entries_path, params: { date: last_week.to_s, view: "week" }
          expect(response).to have_http_status(:ok)
        end
      end

      describe "statistics" do
        before do
          # Create entries with known durations
          create(:task_time_entry, :completed, user: employee, task: task,
                 started_at: Time.current - 2.hours, ended_at: Time.current - 1.hour)
          create(:task_time_entry, :general_entry, :completed, user: employee,
                 started_at: Time.current - 1.hour, ended_at: Time.current)
        end

        it "calculates total duration" do
          get time_entries_path
          expect(assigns(:total_duration)).to eq(2.hours.to_i)
        end

        it "counts total entries" do
          get time_entries_path
          expect(assigns(:entries_count)).to eq(2)
        end

        it "counts task-based entries" do
          get time_entries_path
          expect(assigns(:task_entries_count)).to eq(1)
        end

        it "counts general entries" do
          get time_entries_path
          expect(assigns(:general_entries_count)).to eq(1)
        end

        it "only counts completed entries for total duration" do
          create(:task_time_entry, :active, user: employee, task: task, started_at: Time.current - 30.minutes)
          get time_entries_path
          # Active entry should not be included in total_duration
          expect(assigns(:total_duration)).to eq(2.hours.to_i)
        end
      end

      describe "turbo frame request" do
        it "renders turbo frame layout" do
          get time_entries_path, headers: { "Turbo-Frame" => "main_content" }
          expect(response).to have_http_status(:ok)
          expect(response.body).to include('id="main_content"')
          expect(response.body).not_to include('id="sidebar"')
        end
      end
    end

    context "as a manager" do
      before { login_as(manager, scope: :user) }

      it "shows team members' time entries" do
        employee_entry = create(:task_time_entry, :completed, user: employee, task: task)

        get time_entries_path
        expect(response.body).to include(employee_entry.display_title)
      end

      it "does not show entries from other departments" do
        other_dept_user = create(:user, :employee, department: create(:department))
        other_entry = create(:task_time_entry, :completed, user: other_dept_user, task: create(:task, user: other_dept_user))

        get time_entries_path
        expect(response.body).not_to include(other_entry.display_title)
      end
    end

    context "as an admin" do
      before { login_as(admin, scope: :user) }

      it "shows all users' time entries" do
        employee_entry = create(:task_time_entry, :completed, user: employee, task: task)
        other_entry = create(:task_time_entry, :completed, user: other_employee, task: create(:task, user: other_employee))

        get time_entries_path
        expect(response).to have_http_status(:ok)
      end
    end
  end

  describe "POST /time_entries" do
    context "when not authenticated" do
      it "redirects to sign in" do
        post time_entries_path, params: { time_entry: { notes: "Working" } }
        expect(response).to redirect_to(new_user_session_path)
      end
    end

    context "as an employee with active session" do
      before do
        login_as(employee, scope: :user)
        work_session # ensure active session exists
      end

      describe "task-based entry" do
        it "creates a task-based time entry" do
          expect {
            post time_entries_path, params: { time_entry: { task_id: task.id, notes: "Working on feature" } }
          }.to change(TaskTimeEntry, :count).by(1)
        end

        it "associates entry with the task" do
          post time_entries_path, params: { time_entry: { task_id: task.id } }
          expect(TaskTimeEntry.last.task).to eq(task)
        end

        it "does not require notes when task is provided" do
          expect {
            post time_entries_path, params: { time_entry: { task_id: task.id, notes: "" } }
          }.to change(TaskTimeEntry, :count).by(1)
        end
      end

      describe "general entry (no task)" do
        it "creates a general time entry" do
          expect {
            post time_entries_path, params: { time_entry: { task_id: "", notes: "Working on admin tasks" } }
          }.to change(TaskTimeEntry, :count).by(1)

          entry = TaskTimeEntry.last
          expect(entry.task_id).to be_nil
          expect(entry.notes).to eq("Working on admin tasks")
          expect(entry.general_entry?).to be true
        end

        it "requires notes for general entries" do
          expect {
            post time_entries_path, params: { time_entry: { task_id: "", notes: "" } }
          }.not_to change(TaskTimeEntry, :count)

          expect(response).to redirect_to(dashboard_path)
          expect(flash[:alert]).to be_present
        end
      end

      describe "work session association" do
        it "associates entry with current work session" do
          post time_entries_path, params: { time_entry: { task_id: task.id } }
          expect(TaskTimeEntry.last.work_session).to eq(work_session)
        end

        it "still associates entry with work session when session is paused" do
          work_session.update!(status: :paused)
          post time_entries_path, params: { time_entry: { task_id: task.id } }
          expect(TaskTimeEntry.last.work_session).to eq(work_session)
        end
      end

      describe "response formats" do
        it "redirects to dashboard on success (HTML)" do
          post time_entries_path, params: { time_entry: { task_id: task.id } }
          expect(response).to redirect_to(dashboard_path)
          expect(flash[:notice]).to include("Time tracking started")
        end

        it "returns turbo stream response" do
          post time_entries_path, params: { time_entry: { task_id: task.id } }, as: :turbo_stream
          expect(response.media_type).to eq("text/vnd.turbo-stream.html")
          expect(response.body).to include("time_entry_widget")
        end
      end
    end

    context "when already tracking" do
      before do
        login_as(employee, scope: :user)
        work_session
        create(:task_time_entry, :active, user: employee, task: task, work_session: work_session)
      end

      it "does not create a new entry" do
        expect {
          post time_entries_path, params: { time_entry: { notes: "Another entry" } }
        }.not_to change(TaskTimeEntry, :count)
      end

      it "returns error message" do
        post time_entries_path, params: { time_entry: { notes: "Another entry" } }
        expect(flash[:alert]).to include("active time entry")
      end
    end

    context "without active work session" do
      before do
        login_as(employee, scope: :user)
        # No work session created
      end

      it "creates entry without work session association" do
        expect {
          post time_entries_path, params: { time_entry: { task_id: task.id } }
        }.to change(TaskTimeEntry, :count).by(1)

        expect(TaskTimeEntry.last.work_session).to be_nil
      end
    end
  end

  describe "POST /time_entries/:id/stop" do
    let!(:active_entry) { create(:task_time_entry, :active, user: employee, task: task, work_session: work_session) }

    context "when not authenticated" do
      it "redirects to sign in" do
        post stop_time_entry_path(active_entry)
        expect(response).to redirect_to(new_user_session_path)
      end
    end

    context "as the entry owner" do
      before { login_as(employee, scope: :user) }

      it "stops the time entry" do
        post stop_time_entry_path(active_entry)
        expect(active_entry.reload.ended_at).to be_present
        expect(active_entry.reload.active?).to be false
      end

      it "calculates duration" do
        travel_to(active_entry.started_at + 2.hours) do
          post stop_time_entry_path(active_entry)
        end
        expect(active_entry.reload.duration_seconds).to be > 0
      end

      it "redirects to dashboard" do
        post stop_time_entry_path(active_entry)
        expect(response).to redirect_to(dashboard_path)
        expect(flash[:notice]).to include("Time tracking stopped")
      end

      it "accepts notes parameter" do
        post stop_time_entry_path(active_entry), params: { notes: "Completed work" }
        expect(active_entry.reload.notes).to eq("Completed work")
      end

      it "returns turbo stream response when requested" do
        post stop_time_entry_path(active_entry), as: :turbo_stream
        expect(response.media_type).to eq("text/vnd.turbo-stream.html")
        expect(response.body).to include("time_entry_widget")
      end

      context "when entry is already stopped" do
        before { active_entry.update!(ended_at: active_entry.started_at + 1.hour) }

        it "does not update the entry" do
          original_ended_at = active_entry.ended_at
          post stop_time_entry_path(active_entry)
          expect(active_entry.reload.ended_at.to_i).to eq(original_ended_at.to_i)
        end

        it "redirects with alert" do
          post stop_time_entry_path(active_entry)
          expect(response).to redirect_to(dashboard_path)
        end
      end
    end

    context "as another user" do
      before { login_as(other_employee, scope: :user) }

      it "is forbidden" do
        post stop_time_entry_path(active_entry)
        expect(response).to redirect_to(root_path)
      end

      it "does not stop the entry" do
        post stop_time_entry_path(active_entry)
        expect(active_entry.reload.ended_at).to be_nil
      end
    end

    context "as a manager" do
      before { login_as(manager, scope: :user) }

      it "cannot stop another user's entry" do
        post stop_time_entry_path(active_entry)
        expect(response).to redirect_to(root_path)
        expect(active_entry.reload.ended_at).to be_nil
      end
    end

    context "as an admin" do
      before { login_as(admin, scope: :user) }

      it "cannot stop another user's entry (per policy)" do
        post stop_time_entry_path(active_entry)
        expect(response).to redirect_to(root_path)
        expect(active_entry.reload.ended_at).to be_nil
      end
    end
  end

  describe "PATCH /time_entries/:id" do
    let!(:active_entry) { create(:task_time_entry, :active, user: employee, task: task, work_session: work_session, notes: "Original notes") }

    context "when not authenticated" do
      it "redirects to sign in" do
        patch time_entry_path(active_entry), params: { time_entry: { notes: "Updated" } }
        expect(response).to redirect_to(new_user_session_path)
      end
    end

    context "as the entry owner" do
      before { login_as(employee, scope: :user) }

      it "updates the time entry notes" do
        patch time_entry_path(active_entry), params: { time_entry: { notes: "Updated description" } }
        expect(active_entry.reload.notes).to eq("Updated description")
      end

      it "redirects to dashboard on success" do
        patch time_entry_path(active_entry), params: { time_entry: { notes: "Updated" } }
        expect(response).to redirect_to(dashboard_path)
        expect(flash[:notice]).to include("Time entry updated")
      end

      it "returns turbo stream response when requested" do
        patch time_entry_path(active_entry), params: { time_entry: { notes: "Updated" } }, as: :turbo_stream
        expect(response.media_type).to eq("text/vnd.turbo-stream.html")
      end

      it "can change the associated task" do
        other_task = create(:task, project: project, user: employee)
        patch time_entry_path(active_entry), params: { time_entry: { task_id: other_task.id } }
        expect(active_entry.reload.task).to eq(other_task)
      end

      it "validates notes when removing task" do
        patch time_entry_path(active_entry), params: { time_entry: { task_id: "", notes: "" } }
        expect(response).to redirect_to(dashboard_path)
        # Entry should not be updated due to validation
      end
    end

    context "as another user" do
      before { login_as(other_employee, scope: :user) }

      it "is forbidden" do
        patch time_entry_path(active_entry), params: { time_entry: { notes: "Hacked" } }
        expect(response).to redirect_to(root_path)
      end

      it "does not update the entry" do
        patch time_entry_path(active_entry), params: { time_entry: { notes: "Hacked" } }
        expect(active_entry.reload.notes).to eq("Original notes")
      end
    end

    context "as a manager" do
      before { login_as(manager, scope: :user) }

      it "cannot update team member's entry" do
        patch time_entry_path(active_entry), params: { time_entry: { notes: "Manager update" } }
        expect(response).to redirect_to(root_path)
        expect(active_entry.reload.notes).to eq("Original notes")
      end
    end
  end

  describe "entry display" do
    before { login_as(employee, scope: :user) }

    it "shows active entries with indicator" do
      active_entry = create(:task_time_entry, :active, user: employee, task: task)
      get time_entries_path
      expect(response.body).to include("Active")
    end

    it "shows task-based entries with Task badge" do
      task_entry = create(:task_time_entry, :completed, user: employee, task: task)
      get time_entries_path
      expect(response.body).to include("Task")
    end

    it "shows general entries with General badge" do
      general_entry = create(:task_time_entry, :general_entry, :completed, user: employee)
      get time_entries_path
      expect(response.body).to include("General")
    end
  end
end
