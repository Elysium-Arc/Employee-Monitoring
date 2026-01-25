# frozen_string_literal: true

require "rails_helper"

RSpec.describe MissedShiftAlertJob, type: :job do
  include ActiveJob::TestHelper

  let(:department) do
    create(:department, :with_manager,
      expected_shift_start: Time.current.change(hour: 9, min: 0),
      shift_grace_period_minutes: 30
    )
  end
  let(:manager) { department.manager }
  let(:employee) { create(:user, :employee, department: department) }

  before do
    create(:notification_preference, user: manager)
    create(:notification_preference, user: employee)
  end

  describe "#perform" do
    context "on a weekday after grace period" do
      around do |example|
        # Run test on a weekday at 10:00 AM (after 9:30 grace period)
        travel_to Time.current.beginning_of_week + 1.day + 10.hours do
          example.run
        end
      end

      context "when employee hasn't started shift" do
        it "creates notification for manager" do
          expect {
            MissedShiftAlertJob.perform_now
          }.to change(Notification, :count).by(1)

          notification = Notification.last
          expect(notification.recipient).to eq(manager)
          expect(notification.notification_type).to eq("missed_shift")
          expect(notification.metadata["employee_id"]).to eq(employee.id)
        end
      end

      context "when employee has started shift" do
        before do
          create(:work_session, :active, user: employee, started_at: Time.current - 1.hour)
        end

        it "does not create notification" do
          expect {
            MissedShiftAlertJob.perform_now
          }.not_to change(Notification, :count)
        end
      end

      context "when notification already sent today" do
        before do
          create(:notification, :missed_shift,
            recipient: manager,
            metadata: { employee_id: employee.id.to_s },
            created_at: 1.hour.ago
          )
        end

        it "does not create duplicate notification" do
          expect {
            MissedShiftAlertJob.perform_now
          }.not_to change(Notification, :count)
        end
      end
    end

    context "on a weekend" do
      around do |example|
        # Run test on Saturday at 10 AM
        # beginning_of_week returns Monday, so + 5.days = Saturday
        saturday_morning = Time.current.beginning_of_week + 5.days + 10.hours
        travel_to saturday_morning do
          example.run
        end
      end

      it "does not check for missed shifts" do
        result = MissedShiftAlertJob.perform_now
        expect(result[:checked]).to eq(0)
        expect(result[:notified]).to eq(0)
      end
    end

    context "before grace period ends" do
      around do |example|
        # Run test at 9:15 AM (before 9:30 grace period)
        travel_to Time.current.beginning_of_week + 1.day + 9.hours + 15.minutes do
          example.run
        end
      end

      it "does not create notification" do
        expect {
          MissedShiftAlertJob.perform_now
        }.not_to change(Notification, :count)
      end
    end

    context "when department has no shift settings" do
      let(:department_no_shift) { create(:department, :with_manager, expected_shift_start: nil) }
      let(:employee_no_shift) { create(:user, :employee, department: department_no_shift) }

      around do |example|
        travel_to Time.current.beginning_of_week + 1.day + 10.hours do
          example.run
        end
      end

      it "skips departments without shift settings" do
        expect {
          MissedShiftAlertJob.perform_now
        }.not_to change { Notification.where(recipient: department_no_shift.manager).count }
      end
    end
  end

  describe "job queueing" do
    it "queues the job" do
      expect {
        MissedShiftAlertJob.perform_later
      }.to have_enqueued_job(MissedShiftAlertJob)
    end

    it "uses the default queue" do
      expect(MissedShiftAlertJob.new.queue_name).to eq("default")
    end
  end
end
