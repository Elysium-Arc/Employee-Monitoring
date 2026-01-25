# frozen_string_literal: true

require "rails_helper"

RSpec.describe TaskTimeEntry, type: :model do
  let(:user) { create(:user) }
  let(:task) { create(:task, user: user) }
  let(:work_session) { create(:work_session, :active, user: user) }

  describe "associations" do
    it { should belong_to(:task).optional }
    it { should belong_to(:work_session).optional }
    it { should belong_to(:user) }
  end

  describe "validations" do
    it "auto-sets started_at on create" do
      entry = build(:task_time_entry, started_at: nil, task: task, user: user)
      entry.valid?
      expect(entry.started_at).to be_present
    end

    it { should validate_numericality_of(:duration_seconds).is_greater_than_or_equal_to(0) }

    context "when task_id is nil" do
      it "requires notes" do
        entry = build(:task_time_entry, task: nil, notes: nil, user: user)
        expect(entry).not_to be_valid
        expect(entry.errors[:notes]).to include("is required when no task is selected")
      end

      it "is valid with notes" do
        entry = build(:task_time_entry, task: nil, notes: "Working on something", user: user)
        expect(entry).to be_valid
      end
    end

    context "when task_id is present" do
      it "does not require notes" do
        entry = build(:task_time_entry, task: task, notes: nil, user: user)
        expect(entry).to be_valid
      end
    end

    context "active entry validation" do
      it "prevents creating multiple active entries for same user" do
        create(:task_time_entry, :active, user: user, task: task)
        new_entry = build(:task_time_entry, :active, user: user, task: task)
        expect(new_entry).not_to be_valid
        expect(new_entry.errors[:base]).to include("User already has an active time entry")
      end
    end
  end

  describe "scopes" do
    let!(:task_entry) { create(:task_time_entry, :completed, user: user, task: task) }
    let!(:general_entry) { create(:task_time_entry, :completed, :without_task, user: user) }

    describe ".with_task" do
      it "returns only entries with tasks" do
        expect(TaskTimeEntry.with_task).to include(task_entry)
        expect(TaskTimeEntry.with_task).not_to include(general_entry)
      end
    end

    describe ".without_task" do
      it "returns only entries without tasks" do
        expect(TaskTimeEntry.without_task).to include(general_entry)
        expect(TaskTimeEntry.without_task).not_to include(task_entry)
      end
    end

    describe ".by_date" do
      let!(:today_entry) { create(:task_time_entry, :completed, user: user, task: task, started_at: Time.current) }
      let!(:yesterday_entry) { create(:task_time_entry, :completed, user: user, task: task, started_at: 1.day.ago) }

      it "returns entries for the specified date" do
        expect(TaskTimeEntry.by_date(Date.current)).to include(today_entry)
        expect(TaskTimeEntry.by_date(Date.current)).not_to include(yesterday_entry)
      end
    end

    describe ".by_week" do
      let!(:this_week_entry) { create(:task_time_entry, :completed, user: user, task: task, started_at: Time.current) }
      let!(:last_week_entry) { create(:task_time_entry, :completed, user: user, task: task, started_at: 2.weeks.ago) }

      it "returns entries for the specified week" do
        expect(TaskTimeEntry.by_week(Date.current)).to include(this_week_entry)
        expect(TaskTimeEntry.by_week(Date.current)).not_to include(last_week_entry)
      end
    end
  end

  describe "#general_entry?" do
    it "returns true when task_id is nil" do
      entry = build(:task_time_entry, :without_task)
      expect(entry.general_entry?).to be true
    end

    it "returns false when task_id is present" do
      entry = build(:task_time_entry, task: task)
      expect(entry.general_entry?).to be false
    end
  end

  describe "#display_title" do
    it "returns task title when task is present" do
      entry = build(:task_time_entry, task: task)
      expect(entry.display_title).to eq(task.title)
    end

    it "returns notes when no task but notes present" do
      entry = build(:task_time_entry, task: nil, notes: "Working on project X")
      expect(entry.display_title).to eq("Working on project X")
    end

    it "truncates long notes" do
      long_notes = "A" * 100
      entry = build(:task_time_entry, task: nil, notes: long_notes)
      expect(entry.display_title.length).to be <= 53 # 50 chars + "..."
    end

    it "returns 'Untitled Time Entry' when no task and no notes" do
      entry = build(:task_time_entry, task: task, notes: nil)
      entry.task = nil
      # Bypass validation for this test
      expect(entry.display_title).to eq("Untitled Time Entry")
    end
  end

  describe "#description" do
    it "returns notes" do
      entry = build(:task_time_entry, notes: "Test notes")
      expect(entry.description).to eq("Test notes")
    end
  end

  describe "#description=" do
    it "sets notes" do
      entry = build(:task_time_entry)
      entry.description = "New description"
      expect(entry.notes).to eq("New description")
    end
  end

  describe ".start_general!" do
    it "creates a new general time entry" do
      expect {
        TaskTimeEntry.start_general!(user: user, description: "Working on admin tasks")
      }.to change(TaskTimeEntry, :count).by(1)
    end

    it "sets the description as notes" do
      entry = TaskTimeEntry.start_general!(user: user, description: "Working on admin tasks")
      expect(entry.notes).to eq("Working on admin tasks")
    end

    it "associates with work_session if provided" do
      entry = TaskTimeEntry.start_general!(user: user, work_session: work_session, description: "Test")
      expect(entry.work_session).to eq(work_session)
    end

    it "sets started_at to current time" do
      freeze_time do
        entry = TaskTimeEntry.start_general!(user: user, description: "Test")
        expect(entry.started_at).to eq(Time.current)
      end
    end

    it "creates entry without task_id" do
      entry = TaskTimeEntry.start_general!(user: user, description: "Test")
      expect(entry.task_id).to be_nil
    end
  end

  describe "#stop!" do
    let(:active_entry) { create(:task_time_entry, :active, user: user, task: task) }

    it "sets ended_at to current time" do
      freeze_time do
        active_entry.stop!
        expect(active_entry.ended_at).to eq(Time.current)
      end
    end

    it "updates notes if provided" do
      active_entry.stop!(notes: "Completed the work")
      expect(active_entry.notes).to eq("Completed the work")
    end

    it "returns true on success" do
      expect(active_entry.stop!).to be true
    end

    it "returns false if already stopped" do
      completed_entry = create(:task_time_entry, :completed, user: user, task: task)
      expect(completed_entry.stop!).to be false
    end
  end

  describe "#formatted_duration" do
    it "formats duration as HH:MM:SS" do
      entry = create(:task_time_entry, started_at: 2.hours.ago + 30.minutes + 45.seconds, ended_at: Time.current, user: user, task: task)
      expect(entry.formatted_duration).to match(/^\d{2}:\d{2}:\d{2}$/)
    end
  end
end
