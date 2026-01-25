# frozen_string_literal: true

class ScreenshotsController < ApplicationController
  include DateParsing

  before_action :set_screenshot, only: [ :show, :destroy ]

  def index
    @screenshots = policy_scope(Screenshot).includes(:user, :work_session, image_attachment: :blob).recent

    # Filters
    if params[:user_id].present? && policy(Screenshot).index?
      @screenshots = @screenshots.where(user_id: params[:user_id])
    end

    if params[:date].present?
      date = safe_parse_date(params[:date])
      @screenshots = @screenshots.where(captured_at: date.all_day)
    elsif params[:start_date].present? && params[:end_date].present?
      start_date, end_date = safe_parse_date_range(params[:start_date], params[:end_date])
      @screenshots = @screenshots.between_dates(start_date, end_date)
    end

    @screenshots = @screenshots.where(activity_level: params[:activity_level]) if params[:activity_level].present?

    @pagy, @screenshots = pagy(@screenshots, limit: 24)

    # Get available users for filter (managers/admins only)
    @users = policy_scope(User).active.order(:first_name) if policy(Screenshot).index?
  end

  def show
    authorize @screenshot
  end

  def create
    work_session = current_user.ongoing_session

    unless work_session&.active?
      return respond_to do |format|
        format.json { render json: { error: "No active work session" }, status: :unprocessable_entity }
      end
    end

    screenshot = work_session.screenshots.build(
      user: current_user,
      captured_at: Time.current,
      activity_level: :active,
      mouse_clicks: 0,
      keystrokes: 0,
      current_window_title: params[:window_title] || "Browser Screen Capture",
      current_app_name: params[:app_name] || "Web Browser"
    )

    if params[:image].present?
      screenshot.image.attach(params[:image])
    end

    if screenshot.save
      ScreenshotProcessingJob.perform_later(screenshot.id)
      respond_to do |format|
        format.json do
          render json: {
            success: true,
            screenshot: {
              id: screenshot.id,
              captured_at: screenshot.captured_at.iso8601
            }
          }, status: :created
        end
      end
    else
      respond_to do |format|
        format.json { render json: { error: screenshot.errors.full_messages }, status: :unprocessable_entity }
      end
    end
  end

  def destroy
    authorize @screenshot
    @screenshot.image.purge if @screenshot.image.attached?
    @screenshot.destroy

    redirect_to screenshots_url, notice: "Screenshot was successfully deleted."
  end

  private

  def set_screenshot
    @screenshot = Screenshot.find(params[:id])
  end
end
