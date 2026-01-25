# frozen_string_literal: true

class ApplicationPolicy
  attr_reader :user, :record

  def initialize(user, record)
    @user = user
    @record = record
  end

  def index?
    false
  end

  def show?
    false
  end

  def create?
    false
  end

  def new?
    create?
  end

  def update?
    false
  end

  def edit?
    update?
  end

  def destroy?
    false
  end

  private

  def admin?
    user&.admin?
  end

  def manager?
    user&.manager?
  end

  def manager_or_admin?
    admin? || manager?
  end

  def same_department?(target_user)
    return false unless user&.department_id

    user.department_id == target_user.department_id
  end

  def can_manage_user?(target_user)
    return true if admin?
    return false unless manager?

    same_department?(target_user)
  end

  class Scope
    def initialize(user, scope)
      @user = user
      @scope = scope
    end

    def resolve
      raise NoMethodError, "You must define #resolve in #{self.class}"
    end

    private

    attr_reader :user, :scope

    def admin?
      user&.admin?
    end

    def manager?
      user&.manager?
    end

    def manager_or_admin?
      admin? || manager?
    end
  end
end
