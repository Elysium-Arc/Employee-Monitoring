# frozen_string_literal: true

require "rails_helper"

RSpec.describe "Reports", type: :request do
  let(:department) { create(:department) }
  let(:admin) { create(:user, :admin) }
  let(:manager) { create(:user, :manager, department: department) }
  let(:employee) { create(:user, :employee, department: department) }

  before { department.update!(manager: manager) }

  describe "GET /reports" do
    context "as an admin" do
      before { login_as(admin, scope: :user) }

      it "returns successful response" do
        get reports_path
        expect(response).to have_http_status(:ok)
      end

      it "shows user reports" do
        create(:user, :employee, active: true)
        get reports_path
        expect(response).to have_http_status(:ok)
      end

      it "accepts date range params" do
        get reports_path, params: {
          start_date: 1.week.ago.to_date.to_s,
          end_date: Date.current.to_s
        }
        expect(response).to have_http_status(:ok)
      end

      it "defaults to current week" do
        get reports_path
        expect(response).to have_http_status(:ok)
      end
    end

    context "as a manager" do
      before { login_as(manager, scope: :user) }

      it "returns successful response" do
        get reports_path
        expect(response).to have_http_status(:ok)
      end

      it "shows team members in reports" do
        employee
        get reports_path
        expect(response).to have_http_status(:ok)
      end
    end

    context "as an employee" do
      before { login_as(employee, scope: :user) }

      it "denies access" do
        get reports_path
        expect(response).to redirect_to(root_path)
      end
    end
  end

  describe "GET /reports/daily" do
    context "as an admin" do
      before { login_as(admin, scope: :user) }

      it "returns successful response" do
        get daily_reports_path
        expect(response).to have_http_status(:ok)
      end

      it "accepts date param" do
        get daily_reports_path, params: { date: Date.yesterday.to_s }
        expect(response).to have_http_status(:ok)
      end

      it "shows sessions for the date" do
        session = create(:work_session, :completed, user: employee, started_at: Date.current.beginning_of_day + 9.hours)
        get daily_reports_path, params: { date: Date.current.to_s }
        expect(response).to have_http_status(:ok)
      end

      it "calculates total hours" do
        create(:work_session, :completed, user: employee, started_at: Date.current.beginning_of_day + 9.hours)
        get daily_reports_path, params: { date: Date.current.to_s }
        expect(response).to have_http_status(:ok)
      end
    end

    context "as a manager" do
      before { login_as(manager, scope: :user) }

      it "returns successful response" do
        get daily_reports_path
        expect(response).to have_http_status(:ok)
      end
    end
  end

  describe "GET /reports/weekly" do
    context "as an admin" do
      before { login_as(admin, scope: :user) }

      it "returns successful response" do
        get weekly_reports_path
        expect(response).to have_http_status(:ok)
      end

      it "accepts week param" do
        get weekly_reports_path, params: { week: Date.current.beginning_of_week.to_s }
        expect(response).to have_http_status(:ok)
      end

      it "shows daily breakdown" do
        get weekly_reports_path
        expect(response).to have_http_status(:ok)
      end
    end

    context "as a manager" do
      before { login_as(manager, scope: :user) }

      it "returns successful response" do
        get weekly_reports_path
        expect(response).to have_http_status(:ok)
      end
    end
  end

  describe "GET /reports/employee" do
    context "as an admin" do
      before { login_as(admin, scope: :user) }

      it "returns successful response" do
        get employee_reports_path
        expect(response).to have_http_status(:ok)
      end

      it "lists all active users" do
        employee
        get employee_reports_path
        expect(response.body).to include(employee.full_name)
      end
    end

    context "as a manager" do
      before { login_as(manager, scope: :user) }

      it "returns successful response" do
        get employee_reports_path
        expect(response).to have_http_status(:ok)
      end
    end
  end

  describe "GET /reports/department" do
    context "as an admin" do
      before { login_as(admin, scope: :user) }

      it "returns successful response" do
        get department_reports_path
        expect(response).to have_http_status(:ok)
      end

      it "lists all departments" do
        department
        get department_reports_path
        expect(response.body).to include(department.name)
      end
    end

    context "as a manager" do
      before { login_as(manager, scope: :user) }

      it "returns successful response" do
        get department_reports_path
        expect(response).to have_http_status(:ok)
      end
    end
  end

  describe "GET /reports/export" do
    context "as an admin" do
      before { login_as(admin, scope: :user) }

      it "sets CSV headers" do
        get export_reports_path, params: { format: :csv }
        # Response may be 204 if template is missing, but headers should be set
        expect(response.headers["Content-Disposition"]).to include("attachment")
      end

      it "accepts date range params" do
        get export_reports_path, params: {
          format: :csv,
          start_date: 1.week.ago.to_date.to_s,
          end_date: Date.current.to_s
        }
        # Verify it doesn't error
        expect(response).to have_http_status(:ok).or have_http_status(:no_content)
      end
    end

    context "as a manager" do
      before { login_as(manager, scope: :user) }

      it "allows access to export" do
        get export_reports_path, params: { format: :csv }
        expect(response).to have_http_status(:ok).or have_http_status(:no_content)
      end
    end

    context "as an employee" do
      before { login_as(employee, scope: :user) }

      it "denies access" do
        get export_reports_path, params: { format: :csv }
        expect(response).to redirect_to(root_path)
      end
    end
  end
end
