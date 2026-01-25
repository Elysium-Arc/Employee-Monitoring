# frozen_string_literal: true

class DepartmentPolicy < ApplicationPolicy
  def index?
    manager_or_admin?
  end

  def show?
    return true if admin?
    return true if user.department_id == record.id
    return true if record.manager_id == user.id

    false
  end

  def create?
    admin?
  end

  def update?
    return true if admin?
    return true if record.manager_id == user.id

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
        scope.where(id: user.department_id)
             .or(scope.where(manager_id: user.id))
      else
        scope.where(id: user.department_id)
      end
    end
  end
end
