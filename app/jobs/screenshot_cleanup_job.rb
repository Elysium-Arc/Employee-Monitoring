# frozen_string_literal: true

class ScreenshotCleanupJob < ApplicationJob
  queue_as :maintenance

  # Default retention period in days
  RETENTION_DAYS = 90

  def perform(retention_days = RETENTION_DAYS)
    Rails.logger.info "Starting screenshot cleanup. Deleting screenshots older than #{retention_days} days."

    cutoff_date = retention_days.days.ago
    old_screenshots = Screenshot.older_than(retention_days)

    deleted_count = 0
    error_count = 0

    old_screenshots.find_each do |screenshot|
      begin
        # Purge the attached image from storage
        screenshot.image.purge if screenshot.image.attached?

        # Delete the screenshot record
        screenshot.destroy!
        deleted_count += 1
      rescue StandardError => e
        Rails.logger.error "Failed to delete screenshot #{screenshot.id}: #{e.message}"
        error_count += 1
      end
    end

    Rails.logger.info "Screenshot cleanup completed. Deleted: #{deleted_count}, Errors: #{error_count}"

    { deleted: deleted_count, errors: error_count }
  end
end
