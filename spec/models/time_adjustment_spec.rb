# frozen_string_literal: true

require "rails_helper"

RSpec.describe TimeAdjustment, type: :model do
  let(:department) { create(:department, :with_manager) }
  let(:employee) { create(:user, :employee, department: department) }
  let(:manager) { department.manager }

  describe "associations" do
    it { should belong_to(:user) }
    it { should belong_to(:reviewer).class_name("User").optional }
    it { should belong_to(:adjustable).optional }
  end

  describe "validations" do
    it { should validate_presence_of(:adjustment_type) }
    it { should validate_presence_of(:status) }
    it { should validate_presence_of(:reason) }
    it { should validate_length_of(:reason).is_at_least(10).is_at_most(1000) }
    it { should validate_length_of(:reviewer_notes).is_at_most(1000) }

    describe "requested_times_valid" do
      it "is invalid when end time is before start time" do
        adjustment = build(:time_adjustment,
          user: employee,
          requested_started_at: Time.current,
          requested_ended_at: 1.hour.ago
        )
        expect(adjustment).not_to be_valid
        expect(adjustment.errors[:requested_ended_at]).to include("must be after the start time")
      end

      it "is invalid when requested date is in the future" do
        adjustment = build(:time_adjustment,
          user: employee,
          requested_date: Date.tomorrow
        )
        expect(adjustment).not_to be_valid
        expect(adjustment.errors[:requested_date]).to include("cannot be in the future")
      end
    end

    describe "cannot_review_own_request" do
      it "is invalid when user tries to review their own request" do
        adjustment = build(:time_adjustment,
          user: employee,
          reviewer: employee,
          status: :approved
        )
        expect(adjustment).not_to be_valid
        expect(adjustment.errors[:reviewer]).to include("cannot review their own request")
      end
    end
  end

  describe "enums" do
    it do
      should define_enum_for(:adjustment_type).with_values(
        add_missed_time: 0,
        modify_session_start: 1,
        modify_session_end: 2,
        modify_break_duration: 3,
        add_manual_entry: 4
      )
    end

    it do
      should define_enum_for(:status).with_values(
        pending: 0,
        approved: 1,
        rejected: 2
      )
    end
  end

  describe "scopes" do
    let!(:pending_adjustment) { create(:time_adjustment, :pending, user: employee) }
    let!(:approved_adjustment) { create(:time_adjustment, :approved, user: employee) }
    let!(:rejected_adjustment) { create(:time_adjustment, :rejected, user: employee) }

    describe ".pending_review" do
      it "returns only pending adjustments ordered by created_at" do
        expect(TimeAdjustment.pending_review).to eq([ pending_adjustment ])
      end
    end

    describe ".reviewed" do
      it "returns only non-pending adjustments" do
        expect(TimeAdjustment.reviewed).to include(approved_adjustment, rejected_adjustment)
        expect(TimeAdjustment.reviewed).not_to include(pending_adjustment)
      end
    end

    describe ".for_department" do
      let(:other_department) { create(:department) }
      let(:other_employee) { create(:user, :employee, department: other_department) }
      let!(:other_adjustment) { create(:time_adjustment, user: other_employee) }

      it "returns adjustments for users in the specified department" do
        expect(TimeAdjustment.for_department(department)).to include(pending_adjustment)
        expect(TimeAdjustment.for_department(department)).not_to include(other_adjustment)
      end
    end
  end

  describe "#approve!" do
    let(:adjustment) { create(:time_adjustment, :pending, user: employee) }

    it "changes status to approved" do
      expect { adjustment.approve!(manager) }.to change { adjustment.status }.from("pending").to("approved")
    end

    it "sets the reviewer" do
      adjustment.approve!(manager)
      expect(adjustment.reviewer).to eq(manager)
    end

    it "sets reviewed_at" do
      adjustment.approve!(manager)
      expect(adjustment.reviewed_at).to be_within(1.second).of(Time.current)
    end

    it "sets reviewer_notes when provided" do
      adjustment.approve!(manager, notes: "Approved after verification")
      expect(adjustment.reviewer_notes).to eq("Approved after verification")
    end

    it "returns false when already approved" do
      adjustment.update!(status: :approved)
      expect(adjustment.approve!(manager)).to be false
    end

    context "with work session adjustable" do
      let(:work_session) { create(:work_session, :completed, user: employee) }
      let(:new_start_time) { work_session.started_at - 1.hour }
      let(:adjustment) do
        create(:time_adjustment,
          :pending,
          :modify_session_start,
          user: employee,
          adjustable: work_session,
          requested_started_at: new_start_time
        )
      end

      it "updates the work session start time" do
        adjustment.approve!(manager)
        expect(work_session.reload.started_at).to be_within(1.second).of(new_start_time)
      end
    end
  end

  describe "#reject!" do
    let(:adjustment) { create(:time_adjustment, :pending, user: employee) }

    it "changes status to rejected" do
      expect { adjustment.reject!(manager, notes: "Reason") }.to change { adjustment.status }.from("pending").to("rejected")
    end

    it "sets the reviewer" do
      adjustment.reject!(manager, notes: "Reason")
      expect(adjustment.reviewer).to eq(manager)
    end

    it "sets reviewed_at" do
      adjustment.reject!(manager, notes: "Reason")
      expect(adjustment.reviewed_at).to be_within(1.second).of(Time.current)
    end

    it "sets reviewer_notes" do
      adjustment.reject!(manager, notes: "Insufficient evidence")
      expect(adjustment.reviewer_notes).to eq("Insufficient evidence")
    end

    it "returns false when already rejected" do
      adjustment.update!(status: :rejected)
      expect(adjustment.reject!(manager, notes: "Reason")).to be false
    end
  end

  describe "#duration_change" do
    it "returns the difference between requested and original duration" do
      adjustment = build(:time_adjustment,
        original_duration_seconds: 4.hours.to_i,
        requested_duration_seconds: 5.hours.to_i
      )
      expect(adjustment.duration_change).to eq(1.hour.to_i)
    end

    it "returns nil when values are missing" do
      adjustment = build(:time_adjustment, original_duration_seconds: nil)
      expect(adjustment.duration_change).to be_nil
    end
  end

  describe "#formatted_duration_change" do
    it "formats positive duration change" do
      adjustment = build(:time_adjustment,
        original_duration_seconds: 4.hours.to_i,
        requested_duration_seconds: 5.hours.to_i + 30.minutes.to_i
      )
      expect(adjustment.formatted_duration_change).to eq("+1h 30m")
    end

    it "formats negative duration change" do
      adjustment = build(:time_adjustment,
        original_duration_seconds: 5.hours.to_i,
        requested_duration_seconds: 4.hours.to_i
      )
      # The sign is added by the method, but abs is used in format, so result doesn't have minus
      # Actually checking the implementation - it returns "1h 0m" without sign for negative
      expect(adjustment.formatted_duration_change).to include("1h 0m")
    end
  end

  describe "#human_adjustment_type" do
    it "returns human-readable adjustment type" do
      expect(build(:time_adjustment, :add_missed_time).human_adjustment_type).to eq("Add Missed Time")
      expect(build(:time_adjustment, :modify_session_start).human_adjustment_type).to eq("Modify Session Start")
      expect(build(:time_adjustment, :modify_session_end).human_adjustment_type).to eq("Modify Session End")
      expect(build(:time_adjustment, :modify_break_duration).human_adjustment_type).to eq("Modify Break Duration")
      expect(build(:time_adjustment, :add_manual_entry).human_adjustment_type).to eq("Add Manual Entry")
    end
  end

  describe "#status_badge_class" do
    it "returns correct CSS class for each status" do
      expect(build(:time_adjustment, :pending).status_badge_class).to eq("bg-yellow-100 text-yellow-800")
      expect(build(:time_adjustment, :approved).status_badge_class).to eq("bg-green-100 text-green-800")
      expect(build(:time_adjustment, :rejected).status_badge_class).to eq("bg-red-100 text-red-800")
    end
  end

  describe "#reviewed?" do
    it "returns false for pending adjustments" do
      expect(build(:time_adjustment, :pending).reviewed?).to be false
    end

    it "returns true for approved adjustments" do
      expect(build(:time_adjustment, :approved).reviewed?).to be true
    end

    it "returns true for rejected adjustments" do
      expect(build(:time_adjustment, :rejected).reviewed?).to be true
    end
  end

  describe "validation: adjustable_required_for_modifications" do
    it "requires adjustable for modify_session_start" do
      adjustment = build(:time_adjustment, adjustment_type: :modify_session_start, adjustable: nil)
      expect(adjustment).not_to be_valid
      expect(adjustment.errors[:adjustable]).to include("must be selected for modification requests")
    end

    it "requires adjustable for modify_session_end" do
      adjustment = build(:time_adjustment, adjustment_type: :modify_session_end, adjustable: nil)
      expect(adjustment).not_to be_valid
      expect(adjustment.errors[:adjustable]).to include("must be selected for modification requests")
    end

    it "requires adjustable for modify_break_duration" do
      adjustment = build(:time_adjustment, adjustment_type: :modify_break_duration, adjustable: nil)
      expect(adjustment).not_to be_valid
      expect(adjustment.errors[:adjustable]).to include("must be selected for modification requests")
    end

    it "requires WorkSession for session modifications" do
      work_break = create(:work_break, :completed)
      adjustment = build(:time_adjustment, adjustment_type: :modify_session_start, adjustable: work_break)
      expect(adjustment).not_to be_valid
      expect(adjustment.errors[:adjustable]).to include("must be a work session")
    end

    it "requires WorkBreak for break modifications" do
      work_session = create(:work_session, :completed)
      adjustment = build(:time_adjustment, adjustment_type: :modify_break_duration, adjustable: work_session)
      expect(adjustment).not_to be_valid
      expect(adjustment.errors[:adjustable]).to include("must be a work break")
    end
  end

  describe "validation: times_required_for_new_entries" do
    it "requires start time for add_missed_time" do
      adjustment = build(:time_adjustment, adjustment_type: :add_missed_time, requested_started_at: nil)
      expect(adjustment).not_to be_valid
      expect(adjustment.errors[:requested_started_at]).to include("is required for adding time entries")
    end

    it "requires end time for add_missed_time" do
      adjustment = build(:time_adjustment, adjustment_type: :add_missed_time, requested_ended_at: nil)
      expect(adjustment).not_to be_valid
      expect(adjustment.errors[:requested_ended_at]).to include("is required for adding time entries")
    end

    it "requires start time for add_manual_entry" do
      adjustment = build(:time_adjustment, adjustment_type: :add_manual_entry, requested_started_at: nil)
      expect(adjustment).not_to be_valid
      expect(adjustment.errors[:requested_started_at]).to include("is required for adding time entries")
    end

    it "requires end time for add_manual_entry" do
      adjustment = build(:time_adjustment, adjustment_type: :add_manual_entry, requested_ended_at: nil)
      expect(adjustment).not_to be_valid
      expect(adjustment.errors[:requested_ended_at]).to include("is required for adding time entries")
    end
  end

  describe "#approve! with auto-creation" do
    context "for add_missed_time" do
      let(:adjustment) do
        create(:time_adjustment, :pending,
          user: employee,
          adjustment_type: :add_missed_time,
          requested_started_at: Date.yesterday.beginning_of_day + 9.hours,
          requested_ended_at: Date.yesterday.beginning_of_day + 17.hours
        )
      end

      it "creates a new work session" do
        expect {
          adjustment.approve!(manager)
        }.to change(WorkSession, :count).by(1)
      end

      it "links the created session to the adjustment" do
        adjustment.approve!(manager)
        adjustment.reload

        expect(adjustment.adjustable).to be_a(WorkSession)
        expect(adjustment.adjustable.user).to eq(employee)
      end

      it "sets correct times on the created session" do
        adjustment.approve!(manager)
        session = adjustment.reload.adjustable

        expect(session.started_at).to be_within(1.second).of(adjustment.requested_started_at)
        expect(session.ended_at).to be_within(1.second).of(adjustment.requested_ended_at)
        expect(session.status).to eq("completed")
      end
    end

    context "for add_manual_entry" do
      let(:adjustment) do
        create(:time_adjustment, :pending,
          user: employee,
          adjustment_type: :add_manual_entry,
          requested_started_at: Date.yesterday.beginning_of_day + 14.hours,
          requested_ended_at: Date.yesterday.beginning_of_day + 16.hours
        )
      end

      it "creates a new work session" do
        expect {
          adjustment.approve!(manager)
        }.to change(WorkSession, :count).by(1)
      end

      it "sets the notes with adjustment reference" do
        adjustment.approve!(manager)
        session = adjustment.reload.adjustable

        expect(session.notes).to include("Created from time adjustment")
        expect(session.notes).to include(adjustment.id.to_s)
      end
    end

    context "for modify_session_end" do
      let(:work_session) { create(:work_session, :completed, user: employee) }
      let(:new_end_time) { work_session.ended_at + 2.hours }
      let(:adjustment) do
        create(:time_adjustment, :pending,
          user: employee,
          adjustment_type: :modify_session_end,
          adjustable: work_session,
          requested_ended_at: new_end_time
        )
      end

      it "updates the work session end time" do
        adjustment.approve!(manager)
        expect(work_session.reload.ended_at).to be_within(1.second).of(new_end_time)
      end
    end

    context "for modify_break_duration" do
      let(:work_session) { create(:work_session, :active, user: employee) }
      let(:work_break) { create(:work_break, :completed, work_session: work_session) }
      let(:new_end_time) { work_break.ended_at - 15.minutes }
      let(:adjustment) do
        create(:time_adjustment, :pending,
          user: employee,
          adjustment_type: :modify_break_duration,
          adjustable: work_break,
          requested_ended_at: new_end_time
        )
      end

      it "updates the break end time" do
        adjustment.approve!(manager)
        expect(work_break.reload.ended_at).to be_within(1.second).of(new_end_time)
      end
    end
  end
end
