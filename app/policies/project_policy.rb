# frozen_string_literal: true

class ProjectPolicy < ApplicationPolicy
  def index?
    true
  end

  def show?
    return true if admin?
    return true if record.department_id == user.department_id
    return true if record.tasks.where(user_id: user.id).exists?

    false
  end

  def create?
    manager_or_admin?
  end

  def update?
    return true if admin?
    return true if manager? && record.department_id == user.department_id

    false
  end

  def destroy?
    return true if admin?
    return true if manager? && record.department_id == user.department_id

    false
  end

  class Scope < ApplicationPolicy::Scope
    def resolve
      if admin?
        scope.all
      elsif manager?
        scope.where(department_id: user.department_id)
      else
        project_ids = Task.where(user_id: user.id).distinct.pluck(:project_id)
        scope.where(id: project_ids)
             .or(scope.where(department_id: user.department_id))
      end
    end
  end
end
