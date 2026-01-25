# frozen_string_literal: true

require "rails_helper"

RSpec.describe IdleAlertJob, type: :job do
  include ActiveJob::TestHelper

  let(:department) { create(:department, :with_manager) }
  let(:manager) { department.manager }
  let(:employee) { create(:user, :employee, department: department) }

  before do
    create(:notification_preference, user: manager, idle_threshold_minutes: 30)
    create(:notification_preference, user: employee)
  end

  describe "#perform" do
    context "with active session exceeding idle threshold" do
      let!(:work_session) do
        create(:work_session, :active, user: employee, started_at: 2.hours.ago)
      end

      before do
        # Backdate ALL activity logs (including the session_start log created by callback)
        # to simulate that the employee has been idle for 45+ minutes
        work_session.activity_logs.update_all(created_at: 45.minutes.ago)
      end

      it "creates notification for manager" do
        expect {
          IdleAlertJob.perform_now
        }.to change(Notification, :count).by(1)

        notification = Notification.last
        expect(notification.recipient).to eq(manager)
        expect(notification.notification_type).to eq("long_idle")
        expect(notification.actor).to eq(employee)
      end

      it "returns job statistics" do
        result = IdleAlertJob.perform_now
        expect(result[:checked]).to be >= 1
        expect(result[:notified]).to eq(1)
      end
    end

    context "with active session below idle threshold" do
      let!(:work_session) do
        create(:work_session, :active, user: employee, started_at: 1.hour.ago)
      end

      before do
        # Backdate all activity logs to 5 minutes ago - below the 30 minute threshold
        work_session.activity_logs.update_all(created_at: 5.minutes.ago)
      end

      it "does not create notification" do
        expect {
          IdleAlertJob.perform_now
        }.not_to change(Notification, :count)
      end
    end

    context "with no active sessions" do
      it "does not create any notifications" do
        expect {
          IdleAlertJob.perform_now
        }.not_to change(Notification, :count)
      end

      it "returns zero stats" do
        result = IdleAlertJob.perform_now
        expect(result[:checked]).to eq(0)
        expect(result[:notified]).to eq(0)
      end
    end

    context "when employee has no manager" do
      let(:employee_no_dept) { create(:user, :employee, department: nil) }

      let!(:work_session) do
        create(:work_session, :active, user: employee_no_dept, started_at: 2.hours.ago)
      end

      before do
        # Backdate all activity logs to simulate idle time
        work_session.activity_logs.update_all(created_at: 45.minutes.ago)
      end

      it "does not create notification" do
        expect {
          IdleAlertJob.perform_now
        }.not_to change(Notification, :count)
      end
    end

    context "when notification was already sent recently" do
      let!(:work_session) do
        create(:work_session, :active, user: employee, started_at: 2.hours.ago)
      end

      before do
        # Backdate all activity logs to simulate idle time
        work_session.activity_logs.update_all(created_at: 45.minutes.ago)

        # Create a recent notification to prevent duplicates
        notification = create(:notification, :long_idle, recipient: manager, actor: employee, notifiable: work_session)
        notification.update_column(:created_at, 30.minutes.ago)
      end

      it "does not create duplicate notification" do
        expect {
          IdleAlertJob.perform_now
        }.not_to change(Notification, :count)
      end
    end
  end

  describe "job queueing" do
    it "queues the job" do
      expect {
        IdleAlertJob.perform_later
      }.to have_enqueued_job(IdleAlertJob)
    end

    it "uses the default queue" do
      expect(IdleAlertJob.new.queue_name).to eq("default")
    end
  end
end
