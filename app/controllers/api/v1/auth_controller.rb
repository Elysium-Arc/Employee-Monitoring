# frozen_string_literal: true

module Api
  module V1
    class AuthController < ActionController::API
      include ActionController::HttpAuthentication::Token::ControllerMethods

      # Login doesn't require authentication
      def login
        email = params[:email]
        password = params[:password]
        device_name = params[:device_name] || "Unknown Device"

        if email.blank? || password.blank?
          return render_error("Email and password are required", status: :bad_request)
        end

        user = User.find_by(email: email.downcase)

        if user&.valid_password?(password)
          unless user.active?
            return render_error("Your account has been deactivated", status: :forbidden)
          end

          # Generate a new agent token
          token = user.generate_agent_token!(device_name: device_name)

          render json: {
            success: true,
            token: token,
            user: {
              id: user.id,
              email: user.email,
              first_name: user.first_name,
              last_name: user.last_name,
              full_name: user.full_name,
              role: user.role,
              department: user.department&.name
            }
          }, status: :ok
        else
          render_error("Invalid email or password", status: :unauthorized)
        end
      end

      def logout
        authenticate_with_http_token do |token, _options|
          token_digest = Digest::SHA256.hexdigest(token)
          agent_token = AgentToken.active.find_by(token_digest: token_digest)

          if agent_token
            agent_token.revoke!
            return render json: { success: true, message: "Logged out successfully" }, status: :ok
          end
        end

        render_error("Invalid or missing authentication token", status: :unauthorized)
      end

      private

      def render_error(message, status: :unprocessable_entity)
        render json: { success: false, error: message }, status: status
      end
    end
  end
end
