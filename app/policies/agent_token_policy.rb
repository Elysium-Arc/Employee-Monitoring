# frozen_string_literal: true

class AgentTokenPolicy < ApplicationPolicy
  def index?
    record.user == user || admin?
  end

  def show?
    record.user == user || admin?
  end

  def create?
    record.user == user || admin?
  end

  def destroy?
    record.user == user || admin?
  end

  def revoke?
    record.user == user || admin?
  end

  class Scope < ApplicationPolicy::Scope
    def resolve
      if admin?
        scope.all
      else
        scope.where(user_id: user.id)
      end
    end
  end
end
