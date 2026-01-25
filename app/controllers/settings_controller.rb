# frozen_string_literal: true

class SettingsController < ApplicationController
  def show
    redirect_to profile_settings_path
  end

  def profile
    @user = current_user
  end

  def update_profile
    @user = current_user

    if @user.update(profile_params)
      redirect_to profile_settings_path, notice: "Profile updated successfully."
    else
      render :profile, status: :unprocessable_entity
    end
  end

  def tokens
    @agent_tokens = current_user.agent_tokens.order(created_at: :desc)
  end

  def notifications
    @user = current_user
  end

  def update_notifications
    # Placeholder for notification preferences
    redirect_to notifications_settings_path, notice: "Notification preferences updated."
  end

  def system
    require_admin!
    return if performed?
    @settings = {
      screenshot_interval: 300,
      retention_days: 90,
      idle_threshold: 180
    }
  end

  def update_system
    require_admin!
    return if performed?
    # Placeholder for system settings update
    redirect_to system_settings_path, notice: "System settings updated."
  end

  private

  def profile_params
    params.require(:user).permit(:first_name, :last_name, :avatar)
  end
end
