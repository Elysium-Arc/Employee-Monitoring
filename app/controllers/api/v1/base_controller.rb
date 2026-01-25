# frozen_string_literal: true

module Api
  module V1
    class BaseController < ActionController::API
      include ActionController::HttpAuthentication::Token::ControllerMethods

      before_action :authenticate_agent!

      attr_reader :current_user, :current_agent_token

      rescue_from ActiveRecord::RecordNotFound, with: :not_found
      rescue_from ActiveRecord::RecordInvalid, with: :unprocessable_entity
      rescue_from ActionController::ParameterMissing, with: :bad_request

      private

      def authenticate_agent!
        authenticate_with_http_token do |token, _options|
          token_digest = Digest::SHA256.hexdigest(token)
          @current_agent_token = AgentToken.active.find_by(token_digest: token_digest)

          if @current_agent_token
            @current_agent_token.touch(:last_used_at)
            @current_user = @current_agent_token.user
            return true
          end
        end

        render_unauthorized
      end

      def current_work_session
        @current_work_session ||= current_user&.current_session
      end

      def render_success(status: :ok, **data)
        render json: { success: true, **data }, status: status
      end

      def render_error(message, status: :unprocessable_entity, errors: nil)
        response = { success: false, error: message }
        response[:errors] = errors if errors.present?
        render json: response, status: status
      end

      def render_unauthorized
        render json: { success: false, error: "Invalid or missing authentication token" }, status: :unauthorized
      end

      def not_found(exception)
        render_error(exception.message, status: :not_found)
      end

      def unprocessable_entity(exception)
        render_error(exception.message, status: :unprocessable_entity, errors: exception.record&.errors&.full_messages)
      end

      def bad_request(exception)
        render_error(exception.message, status: :bad_request)
      end
    end
  end
end
