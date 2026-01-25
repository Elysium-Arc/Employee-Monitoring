class ApplicationController < ActionController::Base
  include Pundit::Authorization
  include Pagy::Backend

  # Only allow modern browsers supporting webp images, web push, badges, import maps, CSS nesting, and CSS :has.
  allow_browser versions: :modern

  before_action :authenticate_user!
  before_action :configure_permitted_parameters, if: :devise_controller?
  around_action :switch_locale

  layout :set_layout

  rescue_from Pundit::NotAuthorizedError, with: :user_not_authorized

  helper_method :current_work_session

  def current_work_session
    @current_work_session ||= current_user&.ongoing_session
  end

  protected

  def configure_permitted_parameters
    devise_parameter_sanitizer.permit(:sign_up, keys: [ :first_name, :last_name ])
    devise_parameter_sanitizer.permit(:account_update, keys: [ :first_name, :last_name, :avatar, :locale ])
  end

  def switch_locale(&action)
    locale = extract_locale || I18n.default_locale
    I18n.with_locale(locale, &action)
  end

  def extract_locale
    # Priority: params > user preference > browser > default
    params[:locale].presence ||
      current_user&.locale.presence ||
      extract_locale_from_accept_language_header
  end

  def extract_locale_from_accept_language_header
    return unless request.env["HTTP_ACCEPT_LANGUAGE"]

    accepted = request.env["HTTP_ACCEPT_LANGUAGE"].scan(/[a-z]{2}/).first
    I18n.available_locales.map(&:to_s).include?(accepted) ? accepted : nil
  end

  private

  def user_not_authorized
    respond_to do |format|
      format.html do
        flash[:alert] = "You are not authorized to perform this action."
        redirect_back(fallback_location: root_path)
      end
      format.json { render json: { error: "Not authorized" }, status: :forbidden }
      format.turbo_stream { head :forbidden }
    end
  end

  def require_admin!
    unless current_user&.admin?
      flash[:alert] = "You must be an admin to access this area."
      redirect_to root_path
    end
  end

  def require_manager_or_admin!
    unless current_user&.admin? || current_user&.manager?
      flash[:alert] = "You must be a manager or admin to access this area."
      redirect_to root_path
    end
  end

  def set_layout
    if turbo_frame_request? && turbo_frame_request_id == "main_content"
      "turbo_frame"
    else
      "application"
    end
  end
end
