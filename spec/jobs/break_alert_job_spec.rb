# frozen_string_literal: true

require "rails_helper"

RSpec.describe BreakAlertJob, type: :job do
  include ActiveJob::TestHelper

  let(:department) { create(:department, :with_manager) }
  let(:manager) { department.manager }
  let(:employee) { create(:user, :employee, department: department) }

  before do
    create(:notification_preference, user: manager, break_threshold_minutes: 60)
    create(:notification_preference, user: employee)
  end

  describe "#perform" do
    context "with active break exceeding threshold" do
      let(:work_session) { create(:work_session, :active, user: employee) }
      let!(:work_break) { create(:work_break, :active, work_session: work_session, started_at: 75.minutes.ago) }

      it "creates notification for manager" do
        expect {
          BreakAlertJob.perform_now
        }.to change(Notification, :count).by(1)

        notification = Notification.last
        expect(notification.recipient).to eq(manager)
        expect(notification.notification_type).to eq("extended_break")
        expect(notification.actor).to eq(employee)
        expect(notification.notifiable).to eq(work_break)
      end

      it "returns job statistics" do
        result = BreakAlertJob.perform_now
        expect(result[:checked]).to be >= 1
        expect(result[:notified]).to eq(1)
      end
    end

    context "with active break below threshold" do
      let(:work_session) { create(:work_session, :active, user: employee) }
      let!(:work_break) { create(:work_break, :active, work_session: work_session, started_at: 30.minutes.ago) }

      it "does not create notification" do
        expect {
          BreakAlertJob.perform_now
        }.not_to change(Notification, :count)
      end
    end

    context "with completed break" do
      let(:work_session) { create(:work_session, :active, user: employee) }
      let!(:work_break) { create(:work_break, :completed, work_session: work_session, started_at: 2.hours.ago) }

      it "does not check completed breaks" do
        expect {
          BreakAlertJob.perform_now
        }.not_to change(Notification, :count)
      end
    end

    context "when employee has no manager" do
      let(:employee_no_dept) { create(:user, :employee, department: nil) }
      let(:work_session) { create(:work_session, :active, user: employee_no_dept) }
      let!(:work_break) { create(:work_break, :active, work_session: work_session, started_at: 75.minutes.ago) }

      it "does not create notification" do
        expect {
          BreakAlertJob.perform_now
        }.not_to change(Notification, :count)
      end
    end

    context "with no active breaks" do
      it "does not create any notifications" do
        expect {
          BreakAlertJob.perform_now
        }.not_to change(Notification, :count)
      end

      it "returns zero stats" do
        result = BreakAlertJob.perform_now
        expect(result[:checked]).to eq(0)
        expect(result[:notified]).to eq(0)
      end
    end

    context "when notification was already sent recently" do
      let(:work_session) { create(:work_session, :active, user: employee) }
      let!(:work_break) { create(:work_break, :active, work_session: work_session, started_at: 75.minutes.ago) }

      before do
        create(:notification, :extended_break, recipient: manager, actor: employee, notifiable: work_break, created_at: 30.minutes.ago)
      end

      it "does not create duplicate notification" do
        expect {
          BreakAlertJob.perform_now
        }.not_to change(Notification, :count)
      end
    end
  end

  describe "job queueing" do
    it "queues the job" do
      expect {
        BreakAlertJob.perform_later
      }.to have_enqueued_job(BreakAlertJob)
    end

    it "uses the default queue" do
      expect(BreakAlertJob.new.queue_name).to eq("default")
    end
  end
end
