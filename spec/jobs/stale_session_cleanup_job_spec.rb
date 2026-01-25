# frozen_string_literal: true

require "rails_helper"

RSpec.describe StaleSessionCleanupJob, type: :job do
  include ActiveJob::TestHelper

  let(:user) { create(:user) }

  describe "#perform" do
    context "with stale sessions" do
      let!(:stale_session) do
        # Create session that started 15 hours ago
        session = build(:work_session, :active, user: user)
        session.started_at = 15.hours.ago
        session.save!
        # Make all activity logs old too
        session.activity_logs.update_all(created_at: 15.hours.ago)
        session
      end

      let!(:recent_session) do
        create(:work_session, :active, user: create(:user), started_at: 2.hours.ago)
      end

      it "completes stale sessions" do
        StaleSessionCleanupJob.perform_now

        stale_session.reload
        expect(stale_session.status).to eq("completed")
        expect(stale_session.ended_at).to be_present
        expect(stale_session.notes).to include("Auto-completed")
      end

      it "does not affect recent sessions" do
        StaleSessionCleanupJob.perform_now

        recent_session.reload
        expect(recent_session.status).to eq("active")
        expect(recent_session.ended_at).to be_nil
      end
    end

    context "with paused sessions" do
      let!(:stale_paused_session) do
        session = build(:work_session, :paused, user: user)
        session.started_at = 15.hours.ago
        session.save!
        session.activity_logs.update_all(created_at: 15.hours.ago)
        session
      end

      it "also completes stale paused sessions" do
        StaleSessionCleanupJob.perform_now

        stale_paused_session.reload
        expect(stale_paused_session.status).to eq("completed")
      end
    end

    context "with no stale sessions" do
      let!(:active_session) do
        create(:work_session, :active, user: user, started_at: 1.hour.ago)
      end

      it "does not complete any sessions" do
        expect {
          StaleSessionCleanupJob.perform_now
        }.not_to change { active_session.reload.status }
      end
    end

    context "with completed sessions" do
      let!(:completed_session) do
        create(:work_session, :completed, user: user)
      end

      it "ignores already completed sessions" do
        original_ended_at = completed_session.ended_at

        StaleSessionCleanupJob.perform_now

        completed_session.reload
        expect(completed_session.ended_at).to eq(original_ended_at)
      end
    end
  end

  describe "job queueing" do
    it "queues the job" do
      expect {
        StaleSessionCleanupJob.perform_later
      }.to have_enqueued_job(StaleSessionCleanupJob)
    end

    it "uses the maintenance queue" do
      expect(StaleSessionCleanupJob.new.queue_name).to eq("maintenance")
    end
  end
end
