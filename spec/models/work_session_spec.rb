# frozen_string_literal: true

require "rails_helper"

RSpec.describe WorkSession, type: :model do
  let(:user) { create(:user) }
  let(:work_session) { create(:work_session, :active, user: user) }

  describe "associations" do
    it { should belong_to(:user) }
    it { should have_many(:screenshots).dependent(:destroy) }
    it { should have_many(:task_time_entries).dependent(:destroy) }
    it { should have_many(:activity_logs).dependent(:destroy) }
  end

  describe "validations" do
    it { should validate_presence_of(:status) }
    it { should validate_numericality_of(:total_active_seconds).is_greater_than_or_equal_to(0) }
    it { should validate_numericality_of(:total_idle_seconds).is_greater_than_or_equal_to(0) }

    it "sets started_at automatically" do
      session = WorkSession.new(user: user, status: :active)
      session.valid?
      expect(session.started_at).to be_present
    end
  end

  describe "enums" do
    it { should define_enum_for(:status).with_values(active: 0, paused: 1, completed: 2) }
  end

  describe "scopes" do
    describe ".today" do
      let!(:today_session) { create(:work_session, :active, started_at: Time.current) }
      let!(:yesterday_session) { create(:work_session, :active, started_at: 1.day.ago) }

      it "returns only sessions from today" do
        expect(WorkSession.today).to include(today_session)
        expect(WorkSession.today).not_to include(yesterday_session)
      end
    end

    describe ".this_week" do
      let!(:this_week_session) { create(:work_session, :active, started_at: Time.current) }
      let!(:last_week_session) { create(:work_session, :active, started_at: 2.weeks.ago) }

      it "returns only sessions from this week" do
        expect(WorkSession.this_week).to include(this_week_session)
        expect(WorkSession.this_week).not_to include(last_week_session)
      end
    end
  end

  describe "#duration" do
    it "calculates duration for active session" do
      session = create(:work_session, :active, started_at: 2.hours.ago)
      expect(session.duration).to be_within(5).of(2.hours.to_i)
    end

    it "calculates duration for completed session" do
      session = create(:work_session, started_at: 3.hours.ago, ended_at: 1.hour.ago, status: :completed)
      expect(session.duration).to eq(2.hours.to_i)
    end
  end

  describe "#formatted_duration" do
    it "returns duration in HH:MM:SS format" do
      session = create(:work_session, started_at: 2.hours.ago + 30.minutes + 45.seconds, ended_at: Time.current, status: :completed)
      expect(session.formatted_duration).to match(/^\d{2}:\d{2}:\d{2}$/)
    end
  end

  describe "#pause!" do
    it "pauses an active session" do
      expect(work_session.pause!).to be true
      expect(work_session.reload.status).to eq("paused")
    end

    it "returns false for already paused session" do
      work_session.pause!
      expect(work_session.pause!).to be false
    end

    it "creates a break_start activity log" do
      work_session # create session first (creates session_start log)
      expect { work_session.pause! }.to change { ActivityLog.where(activity_type: :break_start).count }.by(1)
    end
  end

  describe "#resume!" do
    let(:paused_session) { create(:work_session, :paused, user: user) }

    it "resumes a paused session" do
      expect(paused_session.resume!).to be true
      expect(paused_session.reload.status).to eq("active")
    end

    it "returns false for active session" do
      expect(work_session.resume!).to be false
    end

    it "creates a break_end activity log" do
      paused_session # create session first
      expect { paused_session.resume! }.to change { ActivityLog.where(activity_type: :break_end).count }.by(1)
    end
  end

  describe "#complete!" do
    it "completes an active session" do
      expect(work_session.complete!).to be true
      work_session.reload
      expect(work_session.status).to eq("completed")
      expect(work_session.ended_at).to be_present
    end

    it "completes a paused session" do
      paused_session = create(:work_session, :paused, user: user)
      expect(paused_session.complete!).to be true
      expect(paused_session.reload.status).to eq("completed")
    end

    it "saves notes" do
      work_session.complete!(notes: "Great day!")
      expect(work_session.reload.notes).to eq("Great day!")
    end

    it "creates a session_end activity log" do
      work_session # create session first
      expect { work_session.complete! }.to change { ActivityLog.where(activity_type: :session_end).count }.by(1)
    end

    it "stops any active task tracking" do
      task = create(:task, user: user)
      entry = create(:task_time_entry, task: task, user: user, work_session: work_session, started_at: 1.hour.ago, ended_at: nil)

      work_session.complete!
      expect(entry.reload.ended_at).to be_present
    end
  end

  describe "#stale?" do
    it "returns false for recent session" do
      session = create(:work_session, :active, started_at: 1.hour.ago)
      create(:activity_log, work_session: session, user: session.user, activity_type: :heartbeat, created_at: 30.minutes.ago)
      expect(session.stale?).to be false
    end

    it "returns true for inactive session" do
      # Create session started 15 hours ago with only the initial session_start log
      session = build(:work_session, :active, user: user)
      session.started_at = 15.hours.ago
      session.save!
      # The session_start log was also created 15 hours ago, making this stale
      session.activity_logs.update_all(created_at: 15.hours.ago)
      expect(session.stale?).to be true
    end

    it "returns false for completed session" do
      session = create(:work_session, :completed, user: user)
      expect(session.stale?).to be false
    end
  end

  describe "#last_activity_at" do
    it "returns the most recent activity time" do
      # Create a session started 20 minutes ago
      session = create(:work_session, :active, user: user, started_at: 20.minutes.ago)
      session.activity_logs.update_all(created_at: 20.minutes.ago)

      # Add a screenshot 5 minutes ago (most recent)
      screenshot = create(:screenshot, work_session: session, user: user, captured_at: 5.minutes.ago)

      expect(session.last_activity_at).to be_within(2.seconds).of(screenshot.captured_at)
    end

    it "returns activity_log time or started_at if no screenshots" do
      # Session has a session_start log created at the same time as started_at
      expect(work_session.last_activity_at).to be_within(2.seconds).of(work_session.started_at)
    end
  end
end
