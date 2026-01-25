# frozen_string_literal: true

require "rails_helper"

RSpec.describe HeartbeatMonitorJob, type: :job do
  include ActiveJob::TestHelper

  let(:department) { create(:department) }
  let(:active_user) { create(:user, department: department) }
  let(:inactive_user) { create(:user, department: department) }

  describe "#perform" do
    context "with active sessions" do
      let!(:recent_session) do
        session = create(:work_session, :active, user: active_user, started_at: 10.minutes.ago)
        create(:activity_log, user: active_user, work_session: session, activity_type: :heartbeat, created_at: 1.minute.ago)
        session
      end

      let!(:stale_session) do
        session = create(:work_session, :active, user: inactive_user, started_at: 10.minutes.ago)
        create(:activity_log, user: inactive_user, work_session: session, activity_type: :heartbeat, created_at: 5.minutes.ago)
        session
      end

      it "broadcasts away status for users without recent heartbeat" do
        expect(ActionCable.server).to receive(:broadcast).with(
          "presence_global",
          hash_including(
            type: "status_update",
            data: hash_including(user_id: inactive_user.id, status: "away")
          )
        ).at_least(:once)

        # Allow department broadcast too
        allow(ActionCable.server).to receive(:broadcast).with(
          "presence_department_#{department.id}",
          anything
        )

        HeartbeatMonitorJob.perform_now
      end
    end

    context "with no active sessions" do
      it "does not broadcast anything" do
        expect(ActionCable.server).not_to receive(:broadcast)
        HeartbeatMonitorJob.perform_now
      end
    end

    context "with paused sessions" do
      let!(:paused_session) { create(:work_session, :paused, user: active_user) }

      it "does not check paused sessions" do
        expect(ActionCable.server).not_to receive(:broadcast)
        HeartbeatMonitorJob.perform_now
      end
    end
  end

  describe "job queueing" do
    it "queues the job" do
      expect {
        HeartbeatMonitorJob.perform_later
      }.to have_enqueued_job(HeartbeatMonitorJob)
    end

    it "uses the default queue" do
      expect(HeartbeatMonitorJob.new.queue_name).to eq("default")
    end
  end
end
