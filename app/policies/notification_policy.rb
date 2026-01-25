# frozen_string_literal: true

class NotificationPolicy < ApplicationPolicy
  # Users can see their own notifications
  def index?
    true
  end

  def show?
    own_notification?
  end

  def mark_as_read?
    own_notification?
  end

  def mark_all_as_read?
    true
  end

  private

  def own_notification?
    record.recipient_id == user.id
  end

  class Scope < ApplicationPolicy::Scope
    def resolve
      scope.where(recipient_id: user.id)
    end
  end
end
