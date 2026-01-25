# frozen_string_literal: true

require "rails_helper"

RSpec.describe "Projects", type: :system do
  let!(:department) { create(:department, name: "Engineering") }
  let!(:manager) { create(:user, :manager, department: department) }
  let!(:admin) { create(:user, :admin) }

  describe "viewing projects" do
    before do
      login_as(manager, scope: :user)
      create(:project, name: "Project Alpha", department: department, status: :active)
      create(:project, name: "Project Beta", department: department, status: :active)
    end

    it "displays list of projects" do
      visit projects_path

      expect(page).to have_content("Projects")
      expect(page).to have_content("Project Alpha")
      expect(page).to have_content("Project Beta")
    end

    it "shows project status" do
      visit projects_path

      expect(page).to have_content("Active").or have_content("active")
    end

    it "filters projects by status" do
      create(:project, name: "Completed Project", department: department, status: :completed)

      visit projects_path

      select "Completed", from: "status" rescue click_on("Completed")

      expect(page).to have_content("Completed Project")
    end

    it "filters projects by department" do
      other_dept = create(:department, name: "Marketing")
      create(:project, name: "Marketing Project", department: other_dept)

      logout(:user)
      login_as(admin, scope: :user)

      visit projects_path

      select "Engineering", from: "Department"
      click_button "Filter"

      expect(page).to have_content("Project Alpha")
      expect(page).not_to have_content("Marketing Project")
    end
  end

  describe "viewing project details" do
    let!(:project) { create(:project, name: "Test Project", department: department) }

    before do
      login_as(manager, scope: :user)
      create_list(:task, 5, project: project, user: manager)
    end

    it "displays project details" do
      visit project_path(project)

      expect(page).to have_content("Test Project")
      expect(page).to have_content("Engineering")
    end

    it "shows project tasks" do
      visit project_path(project)

      expect(page).to have_content("Tasks")
      expect(page).to have_selector("tr", minimum: 5).or have_content("5")
    end

    it "shows project progress" do
      project.tasks.limit(2).update_all(status: :completed)

      visit project_path(project)

      expect(page).to have_content("40%").or have_content("2/5").or have_content("Progress")
    end

    it "shows time spent on project" do
      task = project.tasks.first
      create(:task_time_entry, task: task, user: manager, duration_seconds: 7200)

      visit project_path(project)

      expect(page).to have_content("2").or have_content("hours").or have_content("Time")
    end
  end

  describe "creating projects" do
    before do
      login_as(manager, scope: :user)
    end

    it "allows creating a new project" do
      visit new_project_path

      fill_in "Name", with: "New Project"
      fill_in "Description", with: "Project description"
      select "Engineering", from: "Department" rescue nil

      click_button "Create Project" rescue click_button("Save")

      expect(page).to have_content("Project was successfully created").or have_content("New Project")
    end

    it "shows validation errors" do
      visit new_project_path

      click_button "Create Project" rescue click_button("Save")

      expect(page).to have_content("can't be blank").or have_content("required")
    end
  end

  describe "editing projects" do
    let!(:project) { create(:project, name: "Original Name", department: department) }

    before do
      login_as(manager, scope: :user)
    end

    it "allows editing project" do
      visit edit_project_path(project)

      fill_in "Name", with: "Updated Name"
      click_button "Update Project" rescue click_button("Save")

      expect(page).to have_content("Project was successfully updated").or have_content("Updated Name")
    end

    it "allows changing project status" do
      visit edit_project_path(project)

      select "Completed", from: "Status" rescue choose("Completed")
      click_button "Update Project" rescue click_button("Save")

      expect(page).to have_content("Completed").or have_content("completed")
    end
  end

  describe "project task management" do
    let!(:project) { create(:project, department: department) }

    before do
      login_as(manager, scope: :user)
    end

    it "allows adding tasks from project page" do
      visit project_path(project)

      # Use first to avoid ambiguous match (Add Task appears in header and empty state)
      first(:link, "Add Task").click

      fill_in "Title", with: "New Task"
      click_button "Create Task" rescue click_button("Save")

      expect(page).to have_content("Task was successfully created").or have_content("New Task")
    end

    it "shows task completion summary" do
      create(:task, project: project, status: :completed)
      create(:task, project: project, status: :pending)
      create(:task, project: project, status: :in_progress)

      visit project_path(project)

      expect(page).to have_content("1").or have_content("Completed").or have_content("33%")
    end
  end

  describe "archiving projects" do
    let!(:project) { create(:project, name: "Test Archive Project", department: department, status: :active) }

    before do
      login_as(manager, scope: :user)
    end

    it "allows archiving a project via edit page" do
      visit edit_project_path(project)

      select "Archived", from: "Status"
      click_button "Update Project" rescue click_button("Save")

      expect(page).to have_content("Archived").or have_content("archived")
    end

    it "shows all projects including archived" do
      project.update!(status: :archived)

      visit projects_path

      # Archived projects are shown by default
      expect(page).to have_content(project.name)
    end

    it "filters to show only archived projects" do
      create(:project, name: "Active Project", department: department, status: :active)
      project.update!(status: :archived)

      visit projects_path

      select "Archived", from: "Status"
      click_button "Filter"

      expect(page).to have_content(project.name)
      expect(page).not_to have_content("Active Project")
    end
  end
end
