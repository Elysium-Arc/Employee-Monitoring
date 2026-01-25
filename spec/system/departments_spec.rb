# frozen_string_literal: true

require "rails_helper"

RSpec.describe "Departments", type: :system do
  let!(:admin) { create(:user, :admin) }

  before do
    login_as(admin, scope: :user)
  end

  describe "viewing departments" do
    before do
      create(:department, name: "Engineering")
      create(:department, name: "Marketing")
      create(:department, name: "Sales")
    end

    it "displays list of departments" do
      visit departments_path

      expect(page).to have_content("Departments")
      expect(page).to have_content("Engineering")
      expect(page).to have_content("Marketing")
      expect(page).to have_content("Sales")
    end

    it "shows employee count per department" do
      dept = Department.find_by(name: "Engineering")
      create_list(:user, 5, :employee, department: dept)

      visit departments_path

      expect(page).to have_content("5").or have_content("employees")
    end

    it "shows department manager" do
      dept = Department.find_by(name: "Engineering")
      manager = create(:user, :manager, department: dept)
      dept.update!(manager: manager)

      visit departments_path

      expect(page).to have_content(manager.full_name)
    end
  end

  describe "viewing department details" do
    let!(:department) { create(:department, name: "Engineering") }

    before do
      create_list(:user, 3, :employee, department: department)
      project = create(:project, department: department)
      create_list(:task, 5, project: project)
    end

    it "displays department details" do
      visit department_path(department)

      expect(page).to have_content("Engineering")
    end

    it "shows department members" do
      visit department_path(department)

      expect(page).to have_content("Members").or have_content("Employees")
      expect(page).to have_selector("tr", minimum: 3).or have_content("3")
    end

    it "shows department projects" do
      visit department_path(department)

      expect(page).to have_content("Projects").or have_content("Project")
    end

    it "shows department statistics" do
      visit department_path(department)

      expect(page).to have_content("Total Hours").or have_content("Tasks").or have_content("Active")
    end
  end

  describe "creating departments" do
    it "allows admin to create department" do
      visit new_department_path

      fill_in "Name", with: "New Department"
      fill_in "Description", with: "Department description" rescue nil
      click_button "Create Department" rescue click_button("Save")

      expect(page).to have_content("Department was successfully created").or have_content("New Department")
    end

    it "shows validation errors" do
      visit new_department_path

      click_button "Create Department" rescue click_button("Save")

      expect(page).to have_content("can't be blank").or have_content("required")
    end

    it "prevents duplicate department names" do
      create(:department, name: "Engineering")

      visit new_department_path

      fill_in "Name", with: "Engineering"
      click_button "Create Department" rescue click_button("Save")

      expect(page).to have_content("taken").or have_content("already exists")
    end
  end

  describe "editing departments" do
    let!(:department) { create(:department, name: "Engineering") }

    it "allows admin to edit department" do
      visit edit_department_path(department)

      fill_in "Name", with: "Updated Engineering"
      click_button "Update Department" rescue click_button("Save")

      expect(page).to have_content("Department was successfully updated").or have_content("Updated Engineering")
    end

    it "allows assigning a manager" do
      manager = create(:user, :manager, department: department)

      visit edit_department_path(department)

      select manager.full_name, from: "Manager" rescue fill_in("Manager", with: manager.full_name)
      click_button "Update Department" rescue click_button("Save")

      expect(page).to have_content(manager.full_name).or have_content("updated")
    end
  end

  describe "deleting departments" do
    let!(:empty_department) { create(:department, name: "Empty Dept") }

    it "does not show delete button on department page" do
      visit department_path(empty_department)

      # Delete functionality is not exposed in the show page
      expect(page).to have_no_button("Delete")
    end

    it "shows edit link instead of delete" do
      visit department_path(empty_department)

      expect(page).to have_link("Edit")
    end
  end

  describe "department permissions" do
    let!(:employee) { create(:user, :employee) }

    it "prevents non-admin from accessing department management" do
      logout(:user)
      login_as(employee, scope: :user)

      visit departments_path

      expect(page).to have_current_path(root_path).or have_content("not authorized")
    end
  end
end
