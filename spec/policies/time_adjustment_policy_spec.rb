# frozen_string_literal: true

require "rails_helper"

RSpec.describe TimeAdjustmentPolicy, type: :policy do
  let(:department) { create(:department, :with_manager) }
  let(:manager) { department.manager }
  let(:employee) { create(:user, :employee, department: department) }
  let(:other_employee) { create(:user, :employee, department: create(:department)) }
  let(:admin) { create(:user, :admin) }

  let(:employee_adjustment) { create(:time_adjustment, :pending, user: employee) }
  let(:other_adjustment) { create(:time_adjustment, :pending, user: other_employee) }

  describe "#index?" do
    it "allows any user to view adjustments index" do
      policy = described_class.new(employee, TimeAdjustment)
      expect(policy.index?).to be true
    end
  end

  describe "#pending?" do
    it "allows managers to view pending adjustments" do
      policy = described_class.new(manager, TimeAdjustment)
      expect(policy.pending?).to be true
    end

    it "allows admins to view pending adjustments" do
      policy = described_class.new(admin, TimeAdjustment)
      expect(policy.pending?).to be true
    end

    it "denies employees from viewing pending queue" do
      policy = described_class.new(employee, TimeAdjustment)
      expect(policy.pending?).to be false
    end
  end

  describe "#show?" do
    it "allows user to view their own adjustment" do
      policy = described_class.new(employee, employee_adjustment)
      expect(policy.show?).to be true
    end

    it "allows manager to view department employee's adjustment" do
      policy = described_class.new(manager, employee_adjustment)
      expect(policy.show?).to be true
    end

    it "allows admin to view any adjustment" do
      policy = described_class.new(admin, other_adjustment)
      expect(policy.show?).to be true
    end

    it "denies manager from viewing other department's adjustment" do
      policy = described_class.new(manager, other_adjustment)
      expect(policy.show?).to be false
    end

    it "denies employee from viewing other user's adjustment" do
      policy = described_class.new(employee, other_adjustment)
      expect(policy.show?).to be false
    end
  end

  describe "#create? / #new?" do
    it "allows any user to create adjustment" do
      policy = described_class.new(employee, TimeAdjustment)
      expect(policy.create?).to be true
      expect(policy.new?).to be true
    end
  end

  describe "#update? / #edit?" do
    it "allows user to update their own pending adjustment" do
      policy = described_class.new(employee, employee_adjustment)
      expect(policy.update?).to be true
      expect(policy.edit?).to be true
    end

    it "denies user from updating already approved adjustment" do
      approved_adjustment = create(:time_adjustment, :approved, user: employee)
      policy = described_class.new(employee, approved_adjustment)
      expect(policy.update?).to be false
    end

    it "denies other users from updating adjustment" do
      policy = described_class.new(other_employee, employee_adjustment)
      expect(policy.update?).to be false
    end
  end

  describe "#destroy?" do
    it "allows user to cancel their own pending adjustment" do
      policy = described_class.new(employee, employee_adjustment)
      expect(policy.destroy?).to be true
    end

    it "denies user from cancelling approved adjustment" do
      approved_adjustment = create(:time_adjustment, :approved, user: employee)
      policy = described_class.new(employee, approved_adjustment)
      expect(policy.destroy?).to be false
    end
  end

  describe "#approve? / #reject?" do
    it "allows manager to approve/reject department employee's pending adjustment" do
      policy = described_class.new(manager, employee_adjustment)
      expect(policy.approve?).to be true
      expect(policy.reject?).to be true
    end

    it "allows admin to approve/reject any pending adjustment" do
      policy1 = described_class.new(admin, employee_adjustment)
      policy2 = described_class.new(admin, other_adjustment)
      expect(policy1.approve?).to be true
      expect(policy2.approve?).to be true
    end

    it "denies user from approving their own adjustment" do
      user_as_manager = create(:user, :manager)
      own_adjustment = create(:time_adjustment, :pending, user: user_as_manager)
      policy = described_class.new(user_as_manager, own_adjustment)
      expect(policy.approve?).to be false
    end

    it "denies manager from approving other department's adjustment" do
      policy = described_class.new(manager, other_adjustment)
      expect(policy.approve?).to be false
    end

    it "denies approval of already reviewed adjustment" do
      approved_adjustment = create(:time_adjustment, :approved, user: employee)
      policy = described_class.new(manager, approved_adjustment)
      expect(policy.approve?).to be false
    end

    it "denies employees from approving" do
      adj = create(:time_adjustment, :pending, user: other_employee)
      policy = described_class.new(employee, adj)
      expect(policy.approve?).to be false
    end
  end

  describe "Scope" do
    let!(:employee_adjustment1) { create(:time_adjustment, user: employee) }
    let!(:employee_adjustment2) { create(:time_adjustment, user: employee) }
    let!(:other_dept_adjustment) { create(:time_adjustment, user: other_employee) }

    context "for admin" do
      it "returns all adjustments" do
        scope = Pundit.policy_scope(admin, TimeAdjustment)
        expect(scope).to include(employee_adjustment1, employee_adjustment2, other_dept_adjustment)
      end
    end

    context "for manager" do
      it "returns their own and department adjustments" do
        scope = Pundit.policy_scope(manager, TimeAdjustment)
        expect(scope).to include(employee_adjustment1, employee_adjustment2)
        expect(scope).not_to include(other_dept_adjustment)
      end
    end

    context "for employee" do
      it "returns only their own adjustments" do
        scope = Pundit.policy_scope(employee, TimeAdjustment)
        expect(scope).to include(employee_adjustment1, employee_adjustment2)
        expect(scope).not_to include(other_dept_adjustment)
      end
    end
  end
end
