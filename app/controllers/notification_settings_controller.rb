# frozen_string_literal: true

class NotificationSettingsController < ApplicationController
  before_action :set_notification_preference

  def show
    authorize @notification_preference
  end

  def update
    authorize @notification_preference

    if @notification_preference.update(notification_preference_params)
      respond_to do |format|
        format.html do
          flash[:notice] = "Notification settings updated."
          redirect_to notification_settings_path
        end
        format.json { render json: @notification_preference }
        format.turbo_stream do
          flash.now[:notice] = "Settings saved."
          render turbo_stream: turbo_stream.replace("flash", partial: "layouts/flash")
        end
      end
    else
      respond_to do |format|
        format.html { render :show, status: :unprocessable_entity }
        format.json { render json: @notification_preference.errors, status: :unprocessable_entity }
      end
    end
  end

  private

  def set_notification_preference
    @notification_preference = NotificationPreference.for_user(current_user)
  end

  def notification_preference_params
    params.require(:notification_preference).permit(
      :in_app_long_idle,
      :in_app_missed_shift,
      :in_app_extended_break,
      :in_app_session_auto_ended,
      :in_app_adjustment_requested,
      :in_app_adjustment_resolved,
      :email_long_idle,
      :email_missed_shift,
      :email_extended_break,
      :email_session_auto_ended,
      :email_adjustment_requested,
      :email_adjustment_resolved,
      :idle_threshold_minutes,
      :break_threshold_minutes,
      :quiet_hours_start,
      :quiet_hours_end
    )
  end
end
