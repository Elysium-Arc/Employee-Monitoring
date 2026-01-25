# frozen_string_literal: true

class DashboardPolicy < Struct.new(:user, :dashboard)
  def index?
    true
  end

  def manager?
    user&.manager? || user&.admin?
  end

  def admin?
    user&.admin?
  end
end
