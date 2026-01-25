# frozen_string_literal: true

require "rails_helper"

RSpec.describe User, type: :model do
  let(:department) { create(:department) }
  let(:user) { create(:user, department: department) }

  describe "associations" do
    it { should belong_to(:department).optional }
    it { should have_many(:work_sessions).dependent(:destroy) }
    it { should have_many(:screenshots).dependent(:destroy) }
    it { should have_many(:tasks).dependent(:nullify) }
    it { should have_many(:task_time_entries).dependent(:destroy) }
    it { should have_many(:activity_logs).dependent(:destroy) }
    it { should have_many(:agent_tokens).dependent(:destroy) }
  end

  describe "validations" do
    it { should validate_presence_of(:first_name) }
    it { should validate_presence_of(:last_name) }
    it { should validate_presence_of(:role) }
    it { should validate_length_of(:first_name).is_at_most(50) }
    it { should validate_length_of(:last_name).is_at_most(50) }
  end

  describe "enums" do
    it { should define_enum_for(:role).with_values(employee: 0, manager: 1, admin: 2) }
  end

  describe "scopes" do
    describe ".currently_working" do
      let!(:working_user) { create(:user) }
      let!(:not_working_user) { create(:user) }

      before do
        create(:work_session, :active, user: working_user)
      end

      it "returns users with active work sessions" do
        expect(User.currently_working).to include(working_user)
        expect(User.currently_working).not_to include(not_working_user)
      end
    end
  end

  describe "#full_name" do
    it "returns first and last name" do
      user = create(:user, first_name: "John", last_name: "Doe")
      expect(user.full_name).to eq("John Doe")
    end
  end

  describe "#current_session" do
    it "returns the active work session" do
      session = create(:work_session, :active, user: user)
      expect(user.current_session).to eq(session)
    end

    it "returns nil when no active session" do
      expect(user.current_session).to be_nil
    end

    it "does not return paused sessions" do
      create(:work_session, :paused, user: user)
      expect(user.current_session).to be_nil
    end

    it "does not return completed sessions" do
      create(:work_session, :completed, user: user)
      expect(user.current_session).to be_nil
    end
  end

  describe "#ongoing_session" do
    it "returns the active work session" do
      session = create(:work_session, :active, user: user)
      expect(user.ongoing_session).to eq(session)
    end

    it "returns the paused work session" do
      session = create(:work_session, :paused, user: user)
      expect(user.ongoing_session).to eq(session)
    end

    it "returns nil when no ongoing session" do
      expect(user.ongoing_session).to be_nil
    end

    it "does not return completed sessions" do
      create(:work_session, :completed, user: user)
      expect(user.ongoing_session).to be_nil
    end
  end

  describe "#working?" do
    it "returns true when user has active session" do
      create(:work_session, :active, user: user)
      expect(user.working?).to be true
    end

    it "returns false when user has no active session" do
      expect(user.working?).to be false
    end

    it "returns true when user has paused session" do
      create(:work_session, :paused, user: user)
      expect(user.working?).to be true
    end
  end

  describe "#today_worked_hours" do
    it "sums completed sessions from today" do
      create(:work_session, :completed, user: user, started_at: Date.current.beginning_of_day, ended_at: Date.current.beginning_of_day + 4.hours, total_active_seconds: 4.hours.to_i)

      expect(user.today_worked_hours).to be_within(0.1).of(4.0)
    end

    it "includes current session time" do
      create(:work_session, :active, user: user, started_at: 2.hours.ago)

      expect(user.today_worked_hours).to be_within(0.1).of(2.0)
    end

    it "returns 0 when no sessions" do
      expect(user.today_worked_hours).to eq(0)
    end
  end

  describe "#team_members" do
    let(:manager) { create(:user, :manager, department: department) }
    let!(:team_member1) { create(:user, :employee, department: department) }
    let!(:team_member2) { create(:user, :employee, department: department) }
    let!(:other_employee) { create(:user, :employee, department: create(:department)) }

    it "returns department members for manager" do
      expect(manager.team_members).to include(team_member1, team_member2)
      expect(manager.team_members).not_to include(other_employee)
    end

    it "returns all active users for admin" do
      admin = create(:user, :admin)
      expect(admin.team_members).to include(team_member1, team_member2, other_employee)
    end

    it "returns empty relation for employee" do
      expect(user.team_members).to be_empty
    end
  end

  describe "#tracking_task" do
    let(:task) { create(:task, user: user) }
    let(:work_session) { create(:work_session, :active, user: user) }

    it "returns the currently tracked task" do
      create(:task_time_entry, task: task, user: user, work_session: work_session, started_at: 1.hour.ago, ended_at: nil)
      expect(user.tracking_task).to eq(task)
    end

    it "returns nil when not tracking any task" do
      expect(user.tracking_task).to be_nil
    end

    it "returns nil when task tracking is completed" do
      create(:task_time_entry, task: task, user: user, work_session: work_session, started_at: 2.hours.ago, ended_at: 1.hour.ago)
      expect(user.tracking_task).to be_nil
    end
  end
end
