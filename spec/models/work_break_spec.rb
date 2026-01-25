# frozen_string_literal: true

require "rails_helper"

RSpec.describe WorkBreak, type: :model do
  let(:user) { create(:user) }
  let(:work_session) { create(:work_session, :active, user: user) }

  describe "validations" do
    it "requires started_at" do
      work_break = build(:work_break, work_session: work_session, started_at: nil)
      expect(work_break).not_to be_valid
      expect(work_break.errors[:started_at]).to include("can't be blank")
    end

    it "validates ended_at is after started_at" do
      work_break = build(:work_break, work_session: work_session, started_at: Time.current, ended_at: 1.hour.ago)
      expect(work_break).not_to be_valid
      expect(work_break.errors[:ended_at]).to include("must be after started_at")
    end

    it "prevents overlapping active breaks" do
      create(:work_break, work_session: work_session, started_at: Time.current, ended_at: nil)
      new_break = build(:work_break, work_session: work_session, started_at: Time.current, ended_at: nil)
      expect(new_break).not_to be_valid
      expect(new_break.errors[:base]).to include("Cannot start a new break while another is active")
    end
  end

  describe "scopes" do
    let!(:active_break) { create(:work_break, work_session: work_session, started_at: Time.current, ended_at: nil) }
    let!(:completed_break) { create(:work_break, work_session: work_session, started_at: 2.hours.ago, ended_at: 1.hour.ago) }

    describe ".active" do
      it "returns breaks without ended_at" do
        expect(WorkBreak.active).to include(active_break)
        expect(WorkBreak.active).not_to include(completed_break)
      end
    end

    describe ".completed" do
      it "returns breaks with ended_at" do
        expect(WorkBreak.completed).to include(completed_break)
        expect(WorkBreak.completed).not_to include(active_break)
      end
    end
  end

  describe "#active?" do
    it "returns true when ended_at is nil" do
      work_break = build(:work_break, work_session: work_session, ended_at: nil)
      expect(work_break.active?).to be true
    end

    it "returns false when ended_at is set" do
      work_break = build(:work_break, work_session: work_session, ended_at: Time.current)
      expect(work_break.active?).to be false
    end
  end

  describe "#completed?" do
    it "returns false when ended_at is nil" do
      work_break = build(:work_break, work_session: work_session, ended_at: nil)
      expect(work_break.completed?).to be false
    end

    it "returns true when ended_at is set" do
      work_break = build(:work_break, work_session: work_session, ended_at: Time.current)
      expect(work_break.completed?).to be true
    end
  end

  describe "#duration" do
    it "calculates duration for completed break" do
      work_break = create(:work_break, work_session: work_session, started_at: 2.hours.ago, ended_at: 1.hour.ago)
      expect(work_break.duration).to be_within(5).of(3600)
    end

    it "calculates duration for active break from now" do
      work_break = create(:work_break, work_session: work_session, started_at: 30.minutes.ago, ended_at: nil)
      expect(work_break.duration).to be_within(5).of(1800)
    end
  end

  describe "#formatted_duration" do
    it "formats duration as HH:MM:SS" do
      work_break = create(:work_break, work_session: work_session, started_at: 2.hours.ago + 30.minutes, ended_at: Time.current)
      expect(work_break.formatted_duration).to match(/\d{2}:\d{2}:\d{2}/)
    end
  end

  describe "#end!" do
    it "sets ended_at to current time" do
      work_break = create(:work_break, work_session: work_session, started_at: 30.minutes.ago, ended_at: nil)
      expect { work_break.end! }.to change { work_break.ended_at }.from(nil)
      expect(work_break.ended_at).to be_within(2.seconds).of(Time.current)
    end

    it "returns false if already completed" do
      work_break = create(:work_break, work_session: work_session, started_at: 2.hours.ago, ended_at: 1.hour.ago)
      expect(work_break.end!).to be false
    end
  end
end
