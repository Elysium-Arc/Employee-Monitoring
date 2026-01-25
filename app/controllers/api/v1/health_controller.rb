# frozen_string_literal: true

module Api
  module V1
    class HealthController < ActionController::API
      def show
        render json: {
          status: "ok",
          version: "1.0.0",
          timestamp: Time.current.iso8601
        }
      end
    end
  end
end
