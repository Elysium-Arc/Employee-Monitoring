# frozen_string_literal: true

class WorkBreak < ApplicationRecord
  # Associations
  belongs_to :work_session, counter_cache: true

  # Validations
  validates :started_at, presence: true
  validate :ended_at_after_started_at, if: :ended_at?
  validate :no_overlapping_breaks, on: :create

  # Scopes
  scope :active, -> { where(ended_at: nil) }
  scope :completed, -> { where.not(ended_at: nil) }
  scope :recent, -> { order(started_at: :desc) }

  # Instance methods
  def active?
    ended_at.nil?
  end

  def completed?
    ended_at.present?
  end

  def duration
    end_time = ended_at || Time.current
    (end_time - started_at).to_i
  end

  def formatted_duration
    hours = duration / 3600
    minutes = (duration % 3600) / 60
    seconds = duration % 60
    format("%02d:%02d:%02d", hours, minutes, seconds)
  end

  def end!
    return false if completed?

    update!(ended_at: Time.current)
  end

  private

  def ended_at_after_started_at
    if ended_at < started_at
      errors.add(:ended_at, "must be after started_at")
    end
  end

  def no_overlapping_breaks
    return unless work_session
    return if ended_at.present? # Allow creating completed breaks

    if work_session.work_breaks.active.exists?
      errors.add(:base, "Cannot start a new break while another is active")
    end
  end
end
