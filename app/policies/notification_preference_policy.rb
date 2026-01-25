# frozen_string_literal: true

class NotificationPreferencePolicy < ApplicationPolicy
  def show?
    own_preference?
  end

  def update?
    own_preference?
  end

  private

  def own_preference?
    record.user_id == user.id
  end
end
