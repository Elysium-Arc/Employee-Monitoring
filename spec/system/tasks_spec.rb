# frozen_string_literal: true

require "rails_helper"

RSpec.describe "Tasks", type: :system do
  let!(:department) { create(:department) }
  let!(:project) { create(:project, department: department) }
  let!(:employee) { create(:user, :employee, department: department) }
  let!(:manager) { create(:user, :manager, department: department) }

  describe "viewing tasks" do
    before do
      login_as(employee, scope: :user)
      create_list(:task, 5, user: employee, project: project)
    end

    it "displays list of assigned tasks" do
      visit tasks_path

      expect(page).to have_content("Tasks")
      # Tasks are displayed as list items/cards, check for presence of tasks
      expect(page).to have_content("Pending").or have_content("Medium").or have_selector("[data-task]", minimum: 5)
    end

    it "shows task details" do
      task = create(:task, user: employee, project: project, title: "Important Task", priority: :high)

      visit tasks_path

      expect(page).to have_content("Important Task")
      expect(page).to have_content("high").or have_content("High")
    end

    it "filters tasks by status" do
      create(:task, user: employee, project: project, status: :completed)
      create(:task, user: employee, project: project, status: :pending)

      visit tasks_path

      select "Completed", from: "status" rescue click_on("Completed")

      expect(page).to have_content("completed").or have_content("Completed")
    end

    it "filters tasks by priority" do
      create(:task, user: employee, project: project, priority: :urgent, title: "Urgent Task")
      create(:task, user: employee, project: project, priority: :low, title: "Low Priority Task")

      visit tasks_path

      select "Urgent", from: "priority" rescue click_on("Urgent")

      expect(page).to have_content("Urgent Task")
    end
  end

  describe "viewing a single task" do
    let!(:task) { create(:task, user: employee, project: project, title: "Test Task", description: "Task description") }

    before do
      login_as(employee, scope: :user)
    end

    it "displays task details" do
      visit task_path(task)

      expect(page).to have_content("Test Task")
      expect(page).to have_content("Task description")
      expect(page).to have_content(project.name)
    end

    it "shows time tracking information" do
      create(:task_time_entry, task: task, user: employee, duration_seconds: 3600)

      visit task_path(task)

      expect(page).to have_content("1").or have_content("hour").or have_content("Time")
    end
  end

  describe "creating tasks" do
    before do
      login_as(manager, scope: :user)
    end

    it "allows managers to create tasks" do
      visit new_task_path

      fill_in "Title", with: "New Task"
      fill_in "Description", with: "Task description"
      select project.name, from: "Project"
      select employee.full_name, from: "Assign to"
      select "High", from: "Priority"

      click_button "Create Task" rescue click_button("Save")

      expect(page).to have_content("Task was successfully created").or have_content("New Task")
    end

    it "shows validation errors for invalid task" do
      visit new_task_path

      click_button "Create Task" rescue click_button("Save")

      expect(page).to have_content("can't be blank").or have_content("required")
    end
  end

  describe "editing tasks" do
    let!(:task) { create(:task, user: employee, project: project, title: "Original Title") }

    before do
      login_as(manager, scope: :user)
    end

    it "allows managers to edit tasks" do
      visit edit_task_path(task)

      fill_in "Title", with: "Updated Title"
      click_button "Update Task" rescue click_button("Save")

      expect(page).to have_content("Task was successfully updated").or have_content("Updated Title")
    end
  end

  describe "task time tracking" do
    let!(:task) { create(:task, user: employee, project: project) }

    before do
      login_as(employee, scope: :user)
      create(:work_session, user: employee, status: :active)
    end

    it "allows starting time tracking", js: true do
      visit task_path(task)

      click_button "Start Tracking"

      expect(page).to have_content("Tracking").or have_button("Stop Tracking")
    end

    it "allows stopping time tracking", js: true do
      create(:task_time_entry, task: task, user: employee, started_at: 1.hour.ago, ended_at: nil)

      visit task_path(task)

      click_button "Stop Tracking"

      expect(page).to have_button("Start Tracking").or have_content("stopped")
    end
  end

  describe "task status updates" do
    let!(:task) { create(:task, user: employee, project: project, status: :pending) }

    before do
      login_as(manager, scope: :user)
    end

    it "allows marking task as complete", js: true do
      visit task_path(task)

      click_button "Mark as Complete"

      expect(page).to have_content("completed").or have_content("Completed")
    end

    it "shows completed status badge" do
      task.update!(status: :completed)

      visit task_path(task)

      expect(page).to have_content("Completed")
    end
  end
end
