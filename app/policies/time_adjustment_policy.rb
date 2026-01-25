# frozen_string_literal: true

class TimeAdjustmentPolicy < ApplicationPolicy
  def index?
    true
  end

  def pending?
    manager_or_admin?
  end

  def show?
    own_adjustment? || can_review?
  end

  def create?
    true
  end

  def new?
    create?
  end

  def update?
    own_adjustment? && record.pending?
  end

  def edit?
    update?
  end

  def destroy?
    own_adjustment? && record.pending?
  end

  def approve?
    can_review? && record.pending?
  end

  def reject?
    can_review? && record.pending?
  end

  private

  def own_adjustment?
    record.user_id == user.id
  end

  def can_review?
    return false if record.user_id == user.id # Can't review own
    return true if admin?
    return false unless manager?

    # Managers can review their department's adjustments
    same_department?(record.user)
  end

  class Scope < ApplicationPolicy::Scope
    def resolve
      if admin?
        scope.all
      elsif manager?
        # Managers can see their own + their department's
        scope.joins(:user).where(
          "time_adjustments.user_id = ? OR users.department_id = ?",
          user.id,
          user.department_id
        )
      else
        # Employees can only see their own
        scope.where(user_id: user.id)
      end
    end
  end
end
