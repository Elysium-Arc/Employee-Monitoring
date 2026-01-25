# frozen_string_literal: true

require "rails_helper"

RSpec.describe "TimeAdjustments", type: :request do
  let(:department) { create(:department, :with_manager) }
  let(:manager) { department.manager }
  let(:employee) { create(:user, :employee, department: department) }
  let(:admin) { create(:user, :admin) }

  before do
    create(:notification_preference, user: manager)
    create(:notification_preference, user: employee)
  end

  describe "GET /time_adjustments" do
    before { login_as(employee, scope: :user) }

    let!(:employee_adjustment) { create(:time_adjustment, user: employee) }
    let!(:other_adjustment) { create(:time_adjustment, user: create(:user)) }

    it "returns a successful response" do
      get time_adjustments_path
      expect(response).to have_http_status(:success)
    end

    it "displays user's adjustments" do
      get time_adjustments_path
      expect(response.body).to include(employee_adjustment.human_adjustment_type)
    end
  end

  describe "GET /time_adjustments/pending" do
    context "as manager" do
      before { login_as(manager, scope: :user) }

      let!(:pending_adjustment) { create(:time_adjustment, :pending, user: employee) }
      let!(:approved_adjustment) { create(:time_adjustment, :approved, user: employee) }

      it "returns a successful response" do
        get pending_time_adjustments_path
        expect(response).to have_http_status(:success)
      end

      it "displays only pending adjustments" do
        get pending_time_adjustments_path
        expect(response.body).to include(employee.full_name)
      end
    end

    context "as employee" do
      before { login_as(employee, scope: :user) }

      it "redirects with unauthorized message" do
        get pending_time_adjustments_path
        expect(response).to redirect_to(root_path)
      end
    end
  end

  describe "GET /time_adjustments/:id" do
    let(:adjustment) { create(:time_adjustment, user: employee) }

    context "as the owner" do
      before { login_as(employee, scope: :user) }

      it "returns a successful response" do
        get time_adjustment_path(adjustment)
        expect(response).to have_http_status(:success)
      end
    end

    context "as the manager" do
      before { login_as(manager, scope: :user) }

      it "returns a successful response" do
        get time_adjustment_path(adjustment)
        expect(response).to have_http_status(:success)
      end
    end

    context "as an unrelated user" do
      let(:other_user) { create(:user, department: create(:department)) }
      before { login_as(other_user, scope: :user) }

      it "redirects with unauthorized message" do
        get time_adjustment_path(adjustment)
        expect(response).to redirect_to(root_path)
      end
    end
  end

  describe "GET /time_adjustments/new" do
    before { login_as(employee, scope: :user) }

    it "returns a successful response" do
      get new_time_adjustment_path
      expect(response).to have_http_status(:success)
    end
  end

  describe "POST /time_adjustments" do
    before { login_as(employee, scope: :user) }

    let(:valid_params) do
      {
        time_adjustment: {
          adjustment_type: "add_missed_time",
          reason: "I forgot to clock in when I arrived at 9am. I was working on the project report.",
          requested_date: Date.yesterday,
          requested_started_at: Time.current.yesterday.change(hour: 9),
          requested_ended_at: Time.current.yesterday.change(hour: 17)
        }
      }
    end

    it "creates a new time adjustment" do
      expect {
        post time_adjustments_path, params: valid_params
      }.to change(TimeAdjustment, :count).by(1)
    end

    it "creates notification for manager" do
      expect {
        post time_adjustments_path, params: valid_params
      }.to change(Notification, :count)
    end

    it "redirects to the created adjustment" do
      post time_adjustments_path, params: valid_params
      expect(response).to redirect_to(TimeAdjustment.last)
    end

    context "with invalid params" do
      let(:invalid_params) do
        {
          time_adjustment: {
            adjustment_type: "add_missed_time",
            reason: "Short" # Too short
          }
        }
      end

      it "does not create adjustment" do
        expect {
          post time_adjustments_path, params: invalid_params
        }.not_to change(TimeAdjustment, :count)
      end

      it "renders new template" do
        post time_adjustments_path, params: invalid_params
        expect(response).to have_http_status(:unprocessable_entity)
      end
    end
  end

  describe "PATCH /time_adjustments/:id" do
    before { login_as(employee, scope: :user) }

    let(:adjustment) { create(:time_adjustment, :pending, user: employee) }

    let(:update_params) do
      {
        time_adjustment: {
          reason: "Updated reason: I forgot to clock in when I arrived at 9am. Working on reports all morning."
        }
      }
    end

    it "updates the adjustment" do
      patch time_adjustment_path(adjustment), params: update_params
      expect(adjustment.reload.reason).to include("Updated reason")
    end

    it "redirects to the adjustment" do
      patch time_adjustment_path(adjustment), params: update_params
      expect(response).to redirect_to(adjustment)
    end

    context "when adjustment is already approved" do
      let(:approved_adjustment) { create(:time_adjustment, :approved, user: employee) }

      it "denies the update" do
        patch time_adjustment_path(approved_adjustment), params: update_params
        expect(response).to redirect_to(root_path)
      end
    end
  end

  describe "DELETE /time_adjustments/:id" do
    before { login_as(employee, scope: :user) }

    let!(:adjustment) { create(:time_adjustment, :pending, user: employee) }

    it "destroys the adjustment" do
      expect {
        delete time_adjustment_path(adjustment)
      }.to change(TimeAdjustment, :count).by(-1)
    end

    it "redirects to index" do
      delete time_adjustment_path(adjustment)
      expect(response).to redirect_to(time_adjustments_path)
    end

    context "when adjustment is already approved" do
      let!(:approved_adjustment) { create(:time_adjustment, :approved, user: employee) }

      it "denies deletion" do
        expect {
          delete time_adjustment_path(approved_adjustment)
        }.not_to change(TimeAdjustment, :count)
      end
    end
  end

  describe "POST /time_adjustments/:id/approve" do
    let(:adjustment) { create(:time_adjustment, :pending, user: employee) }

    context "as manager" do
      before { login_as(manager, scope: :user) }

      it "approves the adjustment" do
        post approve_time_adjustment_path(adjustment), params: { notes: "Approved" }
        expect(adjustment.reload).to be_approved
      end

      it "sets reviewer to current user" do
        post approve_time_adjustment_path(adjustment)
        expect(adjustment.reload.reviewer).to eq(manager)
      end

      it "creates notification for employee" do
        expect {
          post approve_time_adjustment_path(adjustment)
        }.to change { Notification.where(recipient: employee).count }.by(1)
      end

      it "redirects to pending queue" do
        post approve_time_adjustment_path(adjustment)
        expect(response).to redirect_to(pending_time_adjustments_path)
      end
    end

    context "as employee" do
      before { login_as(employee, scope: :user) }

      it "denies approval of own request" do
        post approve_time_adjustment_path(adjustment)
        expect(response).to redirect_to(root_path)
        expect(adjustment.reload).to be_pending
      end
    end

    context "as admin" do
      before { login_as(admin, scope: :user) }

      it "approves any adjustment" do
        post approve_time_adjustment_path(adjustment)
        expect(adjustment.reload).to be_approved
      end
    end
  end

  describe "POST /time_adjustments/:id/reject" do
    let(:adjustment) { create(:time_adjustment, :pending, user: employee) }

    context "as manager" do
      before { login_as(manager, scope: :user) }

      it "rejects the adjustment" do
        post reject_time_adjustment_path(adjustment), params: { notes: "Insufficient evidence" }
        expect(adjustment.reload).to be_rejected
      end

      it "sets reviewer notes" do
        post reject_time_adjustment_path(adjustment), params: { notes: "Insufficient evidence" }
        expect(adjustment.reload.reviewer_notes).to eq("Insufficient evidence")
      end

      it "creates notification for employee" do
        expect {
          post reject_time_adjustment_path(adjustment), params: { notes: "Reason" }
        }.to change { Notification.where(recipient: employee).count }.by(1)
      end
    end

    context "as unrelated manager" do
      let(:other_manager) { create(:user, :manager, department: create(:department)) }
      before { login_as(other_manager, scope: :user) }

      it "denies rejection" do
        post reject_time_adjustment_path(adjustment), params: { notes: "Reason" }
        expect(response).to redirect_to(root_path)
        expect(adjustment.reload).to be_pending
      end
    end
  end
end
