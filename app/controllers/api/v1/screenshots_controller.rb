# frozen_string_literal: true

module Api
  module V1
    class ScreenshotsController < BaseController
      def create
        unless current_work_session&.active?
          return render_error("You must have an active work session to upload screenshots")
        end

        unless params[:image].present?
          return render_error("Image is required", status: :bad_request)
        end

        screenshot = current_work_session.screenshots.build(
          user: current_user,
          captured_at: params[:captured_at] || Time.current,
          activity_level: determine_activity_level(params),
          mouse_clicks: params[:mouse_clicks].to_i,
          keystrokes: params[:keystrokes].to_i,
          current_window_title: params[:window_title],
          current_app_name: params[:app_name]
        )

        screenshot.image.attach(params[:image])

        if screenshot.save
          # Queue background processing
          ScreenshotProcessingJob.perform_later(screenshot.id)

          render_success(
            screenshot: serialize_screenshot(screenshot),
            message: "Screenshot uploaded successfully"
          )
        else
          render_error("Failed to save screenshot", errors: screenshot.errors.full_messages)
        end
      end

      def batch
        unless current_work_session&.active?
          return render_error("You must have an active work session to upload screenshots")
        end

        screenshots_data = params[:screenshots]
        unless screenshots_data.is_a?(Array) && screenshots_data.any?
          return render_error("Screenshots array is required", status: :bad_request)
        end

        results = { uploaded: [], failed: [] }

        screenshots_data.each_with_index do |data, index|
          screenshot = current_work_session.screenshots.build(
            user: current_user,
            captured_at: data[:captured_at] || Time.current,
            activity_level: determine_activity_level(data),
            mouse_clicks: data[:mouse_clicks].to_i,
            keystrokes: data[:keystrokes].to_i,
            current_window_title: data[:window_title],
            current_app_name: data[:app_name]
          )

          if data[:image].present?
            screenshot.image.attach(data[:image])
          end

          if screenshot.save
            ScreenshotProcessingJob.perform_later(screenshot.id)
            results[:uploaded] << { index: index, id: screenshot.id }
          else
            results[:failed] << { index: index, errors: screenshot.errors.full_messages }
          end
        end

        render_success(
          uploaded_count: results[:uploaded].count,
          failed_count: results[:failed].count,
          results: results
        )
      end

      private

      def determine_activity_level(data)
        mouse_clicks = data[:mouse_clicks].to_i
        keystrokes = data[:keystrokes].to_i
        total_activity = mouse_clicks + keystrokes

        # Thresholds for 5-minute intervals
        if total_activity >= 50
          :active
        elsif total_activity >= 10
          :idle
        else
          :away
        end
      end

      def serialize_screenshot(screenshot)
        {
          id: screenshot.id,
          captured_at: screenshot.captured_at.iso8601,
          activity_level: screenshot.activity_level,
          mouse_clicks: screenshot.mouse_clicks,
          keystrokes: screenshot.keystrokes,
          current_app_name: screenshot.current_app_name,
          current_window_title: screenshot.current_window_title
        }
      end
    end
  end
end
