# frozen_string_literal: true

class WorkSessionPolicy < ApplicationPolicy
  def index?
    true
  end

  def show?
    return true if record.user == user
    can_manage_user?(record.user)
  end

  def create?
    return true if record.user == user
    false
  end

  def update?
    return true if record.user == user
    false
  end

  def destroy?
    admin?
  end

  class Scope < ApplicationPolicy::Scope
    def resolve
      if admin?
        scope.all
      elsif manager?
        user_ids = User.where(department_id: user.department_id).pluck(:id)
        scope.where(user_id: user_ids)
      else
        scope.where(user_id: user.id)
      end
    end
  end
end
