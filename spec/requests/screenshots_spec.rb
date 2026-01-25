# frozen_string_literal: true

require "rails_helper"

RSpec.describe "Screenshots", type: :request do
  let(:department) { create(:department) }
  let(:admin) { create(:user, :admin) }
  let(:manager) { create(:user, :manager, department: department) }
  let(:employee) { create(:user, :employee, department: department) }
  let(:work_session) { create(:work_session, :active, user: employee) }
  let(:screenshot) { create(:screenshot, user: employee, work_session: work_session) }

  before { department.update!(manager: manager) }

  describe "GET /screenshots" do
    context "as an admin" do
      before { login_as(admin, scope: :user) }

      it "returns successful response" do
        get screenshots_path
        expect(response).to have_http_status(:ok)
      end

      it "lists screenshots" do
        screenshot
        get screenshots_path
        expect(response).to have_http_status(:ok)
      end

      it "filters by user" do
        screenshot
        other_user = create(:user, :employee)
        other_session = create(:work_session, user: other_user)
        other_screenshot = create(:screenshot, user: other_user, work_session: other_session)

        get screenshots_path, params: { user_id: employee.id }
        expect(response).to have_http_status(:ok)
      end

      it "filters by date" do
        screenshot
        get screenshots_path, params: { date: Date.current.to_s }
        expect(response).to have_http_status(:ok)
      end

      it "filters by date range" do
        screenshot
        get screenshots_path, params: {
          start_date: 1.day.ago.to_date.to_s,
          end_date: Date.current.to_s
        }
        expect(response).to have_http_status(:ok)
      end

      it "filters by activity level" do
        active_screenshot = create(:screenshot, :active, user: employee, work_session: work_session)
        idle_screenshot = create(:screenshot, :idle, user: employee, work_session: work_session)

        get screenshots_path, params: { activity_level: "active" }
        expect(response).to have_http_status(:ok)
      end
    end

    context "as a manager" do
      before { login_as(manager, scope: :user) }

      it "returns successful response" do
        get screenshots_path
        expect(response).to have_http_status(:ok)
      end

      it "shows team screenshots" do
        screenshot
        get screenshots_path
        expect(response).to have_http_status(:ok)
      end
    end

    context "as an employee" do
      before { login_as(employee, scope: :user) }

      it "shows own screenshots" do
        screenshot
        get screenshots_path
        expect(response).to have_http_status(:ok)
      end
    end
  end

  describe "GET /screenshots/:id" do
    context "as an admin" do
      before { login_as(admin, scope: :user) }

      it "shows screenshot details" do
        get screenshot_path(screenshot)
        expect(response).to have_http_status(:ok)
      end
    end

    context "as the owner" do
      before { login_as(employee, scope: :user) }

      it "shows screenshot details" do
        get screenshot_path(screenshot)
        expect(response).to have_http_status(:ok)
      end
    end

    context "as another employee" do
      let(:other_employee) { create(:user, :employee, department: department) }

      before { login_as(other_employee, scope: :user) }

      it "denies access and redirects" do
        get screenshot_path(screenshot)
        expect(response).to redirect_to(root_path)
      end
    end
  end

  describe "POST /screenshots" do
    context "as an employee with active session" do
      before do
        login_as(employee, scope: :user)
        work_session
      end

      it "creates a screenshot" do
        expect {
          post screenshots_path, params: {
            window_title: "Test Window",
            app_name: "Test App"
          }, as: :json
        }.to change(Screenshot, :count).by(1)
      end

      it "returns created status" do
        post screenshots_path, params: { window_title: "Test" }, as: :json
        expect(response).to have_http_status(:created)
      end

      it "queues processing job" do
        expect(ScreenshotProcessingJob).to receive(:perform_later).with(kind_of(Integer))
        post screenshots_path, params: { window_title: "Test" }, as: :json
      end
    end

    context "without an active session" do
      before { login_as(employee, scope: :user) }

      it "returns error" do
        post screenshots_path, params: { window_title: "Test" }, as: :json
        expect(response).to have_http_status(:unprocessable_entity)
        expect(JSON.parse(response.body)["error"]).to include("No active work session")
      end
    end

    context "with a paused session" do
      before do
        login_as(employee, scope: :user)
        work_session.pause!
      end

      it "returns error" do
        post screenshots_path, params: { window_title: "Test" }, as: :json
        expect(response).to have_http_status(:unprocessable_entity)
      end
    end
  end

  describe "DELETE /screenshots/:id" do
    context "as an admin" do
      before { login_as(admin, scope: :user) }

      it "deletes the screenshot" do
        screenshot
        expect {
          delete screenshot_path(screenshot)
        }.to change(Screenshot, :count).by(-1)
      end

      it "redirects to screenshots index" do
        delete screenshot_path(screenshot)
        expect(response).to redirect_to(screenshots_url)
      end
    end

    context "as the owner (not admin)" do
      before { login_as(employee, scope: :user) }

      it "denies access - only admins can delete" do
        screenshot
        delete screenshot_path(screenshot)
        expect(response).to redirect_to(root_path)
      end
    end

    context "as another employee" do
      let(:other_employee) { create(:user, :employee, department: department) }

      before { login_as(other_employee, scope: :user) }

      it "denies access and redirects" do
        delete screenshot_path(screenshot)
        expect(response).to redirect_to(root_path)
      end
    end
  end
end
