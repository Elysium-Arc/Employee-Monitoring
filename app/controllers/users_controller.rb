# frozen_string_literal: true

class UsersController < ApplicationController
  include DateParsing

  before_action :set_user, only: [ :show, :edit, :update, :activity, :screenshots, :toggle_active ]
  before_action :require_manager_or_admin!, except: [ :show ]

  def index
    @users = policy_scope(User).includes(:department).order(:first_name)

    @users = @users.where(department_id: params[:department_id]) if params[:department_id].present?
    @users = @users.where(role: params[:role]) if params[:role].present?
    @users = @users.where(active: params[:active] == "true") if params[:active].present?

    if params[:search].present?
      search = "%#{params[:search]}%"
      @users = @users.where("first_name ILIKE ? OR last_name ILIKE ? OR email ILIKE ?", search, search, search)
    end

    @pagy, @users = pagy(@users)
    @departments = Department.ordered
  end

  def show
    authorize @user
    @current_session = @user.current_session
    @recent_sessions = @user.work_sessions.recent.limit(5)
    @active_tasks = @user.active_tasks.includes(:project).limit(5)
    @recent_screenshots = @user.screenshots.includes(image_attachment: :blob).recent.limit(8) if policy(@user).view_screenshots?
  end

  def edit
    authorize @user
    @departments = Department.ordered
  end

  def update
    authorize @user

    if @user.update(user_params)
      redirect_to @user, notice: "User was successfully updated."
    else
      @departments = Department.ordered
      render :edit, status: :unprocessable_entity
    end
  end

  def activity
    authorize @user, :view_activity?

    @work_sessions = @user.work_sessions.recent

    if params[:start_date].present? && params[:end_date].present?
      start_date, end_date = safe_parse_date_range(params[:start_date], params[:end_date])
      @work_sessions = @work_sessions.between_dates(start_date, end_date)
    end

    @pagy, @work_sessions = pagy(@work_sessions, limit: 20)
  end

  def screenshots
    authorize @user, :view_screenshots?

    @screenshots = @user.screenshots.includes(:work_session, image_attachment: :blob).recent

    if params[:date].present?
      date = safe_parse_date(params[:date])
      @screenshots = @screenshots.where(captured_at: date.all_day)
    end

    @pagy, @screenshots = pagy(@screenshots, limit: 24)
  end

  def toggle_active
    authorize @user, :update?

    @user.update!(active: !@user.active)
    status = @user.active? ? "activated" : "deactivated"
    redirect_to @user, notice: "User has been #{status}."
  end

  private

  def set_user
    @user = User.find(params[:id])
  end

  def user_params
    permitted = [ :first_name, :last_name, :department_id, :avatar ]
    permitted += [ :role, :active ] if current_user.admin?
    params.require(:user).permit(permitted)
  end
end
