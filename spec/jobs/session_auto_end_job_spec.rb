# frozen_string_literal: true

require "rails_helper"

RSpec.describe SessionAutoEndJob, type: :job do
  describe "#perform" do
    let(:department) { create(:department, :with_manager) }
    let(:user) { create(:user, :employee, department: department) }

    context "with stale active sessions" do
      let!(:stale_session) do
        create(:work_session, :active, user: user, started_at: 13.hours.ago)
      end

      before do
        # Ensure no recent activity
        allow_any_instance_of(WorkSession).to receive(:last_activity_at).and_return(13.hours.ago)
      end

      it "completes stale sessions" do
        expect { described_class.new.perform }.to change { stale_session.reload.status }.from("active").to("completed")
      end

      it "adds auto-end notes" do
        described_class.new.perform
        expect(stale_session.reload.notes).to eq("Auto-ended due to inactivity")
      end

      it "creates an activity log" do
        expect { described_class.new.perform }.to change(ActivityLog, :count).by_at_least(1)
      end

      it "logs the auto-end activity" do
        described_class.new.perform
        log = ActivityLog.last
        expect(log.activity_type).to eq("session_end")
        expect(log.metadata["auto_ended"]).to be true
      end

      it "sends notification to employee and manager" do
        expect(NotificationService).to receive(:notify_session_auto_ended).with(
          employee: user,
          work_session: stale_session
        )
        described_class.new.perform
      end

      it "returns count of ended sessions" do
        result = described_class.new.perform
        expect(result[:ended]).to eq(1)
        expect(result[:errors]).to eq(0)
      end
    end

    context "with active sessions that have recent activity" do
      let!(:active_session) do
        create(:work_session, :active, user: user, started_at: 13.hours.ago)
      end

      before do
        # Recent activity
        allow_any_instance_of(WorkSession).to receive(:last_activity_at).and_return(5.minutes.ago)
      end

      it "does not complete sessions with recent activity" do
        expect { described_class.new.perform }.not_to change { active_session.reload.status }
      end
    end

    context "with sessions started less than threshold hours ago" do
      let!(:recent_session) do
        create(:work_session, :active, user: user, started_at: 6.hours.ago)
      end

      it "does not complete recent sessions" do
        expect { described_class.new.perform }.not_to change { recent_session.reload.status }
      end
    end

    context "with completed sessions" do
      let!(:completed_session) do
        create(:work_session, :completed, user: user, started_at: 2.days.ago)
      end

      it "ignores already completed sessions" do
        expect { described_class.new.perform }.not_to change { completed_session.reload.updated_at }
      end
    end

    context "when an error occurs during processing" do
      let!(:stale_session) do
        create(:work_session, :active, user: user, started_at: 13.hours.ago)
      end

      before do
        allow_any_instance_of(WorkSession).to receive(:last_activity_at).and_return(13.hours.ago)
        allow_any_instance_of(WorkSession).to receive(:complete!).and_raise(StandardError, "Test error")
      end

      it "logs the error and continues" do
        result = described_class.new.perform
        expect(result[:errors]).to eq(1)
        expect(result[:ended]).to eq(0)
      end
    end

    context "with multiple stale sessions" do
      let(:user2) { create(:user, :employee, department: department) }
      let!(:stale_session1) { create(:work_session, :active, user: user, started_at: 13.hours.ago) }
      let!(:stale_session2) { create(:work_session, :active, user: user2, started_at: 14.hours.ago) }

      before do
        allow_any_instance_of(WorkSession).to receive(:last_activity_at).and_return(13.hours.ago)
      end

      it "completes all stale sessions" do
        result = described_class.new.perform
        expect(result[:ended]).to eq(2)
        expect(stale_session1.reload.status).to eq("completed")
        expect(stale_session2.reload.status).to eq("completed")
      end
    end
  end

  describe "queue" do
    it "is queued in the maintenance queue" do
      expect(described_class.new.queue_name).to eq("maintenance")
    end
  end
end
