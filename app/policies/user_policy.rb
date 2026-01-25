# frozen_string_literal: true

class UserPolicy < ApplicationPolicy
  def index?
    manager_or_admin?
  end

  def show?
    return true if user == record
    return true if admin?
    return true if manager? && same_department?(record)

    false
  end

  def create?
    admin?
  end

  def update?
    return true if admin?
    return true if user == record

    false
  end

  def destroy?
    return false if user == record # Can't delete yourself
    admin?
  end

  def manage?
    can_manage_user?(record)
  end

  def view_screenshots?
    return true if user == record
    can_manage_user?(record)
  end

  def view_activity?
    return true if user == record
    can_manage_user?(record)
  end

  def generate_token?
    return true if user == record
    admin?
  end

  def toggle_active?
    return false if user == record # Can't toggle yourself
    admin?
  end

  class Scope < ApplicationPolicy::Scope
    def resolve
      if admin?
        scope.all
      elsif manager?
        scope.where(department_id: user.department_id)
      else
        scope.where(id: user.id)
      end
    end
  end
end
