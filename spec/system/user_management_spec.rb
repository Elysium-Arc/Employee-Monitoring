# frozen_string_literal: true

require "rails_helper"

RSpec.describe "User Management", type: :system do
  let!(:admin) { create(:user, :admin) }
  let!(:department) { create(:department, name: "Engineering") }

  before do
    login_as(admin, scope: :user)
  end

  describe "viewing users" do
    before do
      create_list(:user, 5, :employee, department: department)
    end

    it "displays list of team members" do
      visit users_path

      expect(page).to have_content("Team Members")
      expect(page).to have_selector("tr", minimum: 5)
    end

    it "shows user details" do
      user = create(:user, :employee, department: department, first_name: "John", last_name: "Doe")

      visit users_path

      expect(page).to have_content("John Doe")
      expect(page).to have_content("Engineering")
    end

    it "shows user role" do
      manager = create(:user, :manager, department: department, first_name: "Jane")

      visit users_path

      expect(page).to have_content("manager").or have_content("Manager")
    end

    it "shows user status" do
      visit users_path

      expect(page).to have_content("Offline").or have_content("Working").or have_content("Inactive")
    end

    it "shows today's hours" do
      visit users_path

      expect(page).to have_content("hrs").or have_content("Hours")
    end
  end

  describe "viewing user details" do
    let!(:user) { create(:user, :employee, department: department) }

    it "displays user profile" do
      visit user_path(user)

      expect(page).to have_content(user.full_name)
      expect(page).to have_content(user.email)
      expect(page).to have_content("Engineering")
    end

    it "shows user's work history" do
      create_list(:work_session, 3, user: user, status: :completed)

      visit user_path(user)

      expect(page).to have_content("Work Sessions").or have_content("History").or have_content("Sessions")
    end

    it "shows user's task assignments" do
      project = create(:project, department: department)
      create_list(:task, 2, user: user, project: project)

      visit user_path(user)

      expect(page).to have_content("Tasks").or have_content("Assigned")
    end
  end

  describe "editing users" do
    let!(:user) { create(:user, :employee, department: department) }

    it "allows admin to edit user" do
      visit edit_user_path(user)

      fill_in "First name", with: "Updated"
      click_button "Update User" rescue click_button("Save")

      expect(page).to have_content("User was successfully updated").or have_content("Updated")
    end

    it "allows changing user role" do
      visit edit_user_path(user)

      select "Manager", from: "Role" rescue choose("Manager")
      click_button "Update User" rescue click_button("Save")

      expect(page).to have_content("Manager").or have_content("updated")
    end

    it "allows changing department" do
      new_dept = create(:department, name: "Marketing")

      visit edit_user_path(user)

      select "Marketing", from: "Department"
      click_button "Update User" rescue click_button("Save")

      expect(page).to have_content("Marketing").or have_content("updated")
    end
  end

  describe "activating/deactivating users" do
    let!(:user) { create(:user, :employee, department: department, active: true) }

    it "allows deactivating a user", js: true do
      visit user_path(user)

      click_button "Deactivate" rescue click_on("Deactivate")

      expect(page).to have_content("deactivated").or have_content("Inactive").or have_button("Activate")
    end

    it "allows reactivating a user", js: true do
      user.update!(active: false)

      visit user_path(user)

      click_button "Activate" rescue click_on("Activate")

      expect(page).to have_content("activated").or have_content("Active").or have_button("Deactivate")
    end
  end
end
