# frozen_string_literal: true

class TaskPolicy < ApplicationPolicy
  def index?
    true
  end

  def show?
    return true if admin?
    return true if record.user == user
    return true if manager? && record.project&.department_id == user.department_id

    false
  end

  def create?
    manager_or_admin?
  end

  def update?
    return true if admin?
    return true if record.user == user
    return true if manager? && record.project&.department_id == user.department_id

    false
  end

  def destroy?
    return true if admin?
    return true if manager? && record.project&.department_id == user.department_id

    false
  end

  def assign?
    manager_or_admin?
  end

  def track_time?
    record.user == user
  end

  class Scope < ApplicationPolicy::Scope
    def resolve
      if admin?
        scope.all
      elsif manager?
        department_project_ids = Project.where(department_id: user.department_id).pluck(:id)
        scope.where(user_id: user.id)
             .or(scope.where(project_id: department_project_ids))
      else
        scope.where(user_id: user.id)
      end
    end
  end
end
