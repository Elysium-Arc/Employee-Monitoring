# frozen_string_literal: true

class ScreenshotProcessingJob < ApplicationJob
  queue_as :default

  def perform(screenshot_id)
    screenshot = Screenshot.find_by(id: screenshot_id)
    return unless screenshot

    # Generate thumbnail variants if image is attached
    if screenshot.image.attached?
      # Pre-generate thumbnail variant
      screenshot.thumbnail.processed
      screenshot.medium_size.processed
    end

    # Update session statistics
    update_session_stats(screenshot)

    # Analyze activity level from metadata
    analyze_activity(screenshot)
  end

  private

  def update_session_stats(screenshot)
    session = screenshot.work_session
    return unless session

    # Update idle/active time based on activity level
    if screenshot.idle? || screenshot.away?
      # Increment idle time (assuming 5 minute intervals)
      session.increment!(:total_idle_seconds, 300)
    else
      session.increment!(:total_active_seconds, 300)
    end
  end

  def analyze_activity(screenshot)
    # Determine activity level based on mouse/keyboard input
    activity_score = screenshot.activity_score

    new_level = if activity_score == 0
      :idle
    elsif activity_score < 10
      :active
    else
      :active
    end

    # Only update if different from current level
    if screenshot.activity_level != new_level.to_s
      screenshot.update_column(:activity_level, Screenshot.activity_levels[new_level])
    end
  end
end
