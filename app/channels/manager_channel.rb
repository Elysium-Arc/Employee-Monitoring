# frozen_string_literal: true

class ManagerChannel < ApplicationCable::Channel
  def subscribed
    return reject unless current_user.manager? || current_user.admin?

    if current_user.admin?
      # Admins see all
      stream_from "presence_global"
      stream_from "sessions_global"
    elsif current_user.manager? && current_user.department_id
      # Managers see their department
      stream_from "presence_department_#{current_user.department_id}"
      stream_from "sessions_department_#{current_user.department_id}"
    end
  end

  def unsubscribed
    # Cleanup if needed
  end
end
