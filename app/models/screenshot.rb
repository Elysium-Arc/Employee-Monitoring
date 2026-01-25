class Screenshot < ApplicationRecord
  # Associations
  belongs_to :work_session, counter_cache: true
  belongs_to :user
  has_one_attached :image

  # Enums
  enum :activity_level, { idle: 0, active: 1, away: 2 }

  # Validations
  validates :captured_at, presence: true
  validates :activity_level, presence: true
  validates :mouse_clicks, numericality: { greater_than_or_equal_to: 0 }
  validates :keystrokes, numericality: { greater_than_or_equal_to: 0 }
  validates :current_window_title, length: { maximum: 500 }
  validates :current_app_name, length: { maximum: 200 }

  # Callbacks
  before_validation :set_captured_at, on: :create

  # Scopes
  scope :today, -> { where(captured_at: Date.current.all_day) }
  scope :this_week, -> { where(captured_at: Date.current.all_week) }
  scope :this_month, -> { where(captured_at: Date.current.all_month) }
  scope :between_dates, ->(start_date, end_date) { where(captured_at: start_date.beginning_of_day..end_date.end_of_day) }
  scope :recent, -> { order(captured_at: :desc) }
  scope :for_user, ->(user_id) { where(user_id: user_id) }
  scope :for_session, ->(session_id) { where(work_session_id: session_id) }
  scope :with_activity, -> { where(activity_level: :active) }
  scope :idle_screenshots, -> { where(activity_level: [ :idle, :away ]) }
  scope :older_than, ->(days) { where("captured_at < ?", days.days.ago) }

  # Instance methods
  def activity_score
    # Calculate an activity score based on mouse clicks and keystrokes
    mouse_clicks + keystrokes
  end

  def has_activity?
    activity_score > 0
  end

  def thumbnail
    return unless image.attached?

    image.variant(resize_to_limit: [ 200, 200 ])
  end

  def medium_size
    return unless image.attached?

    image.variant(resize_to_limit: [ 800, 600 ])
  end

  def image_url
    return unless image.attached?

    Rails.application.routes.url_helpers.rails_blob_url(image, only_path: true)
  end

  def thumbnail_url
    return unless image.attached?

    Rails.application.routes.url_helpers.rails_representation_url(thumbnail, only_path: true)
  end

  def metadata
    {
      captured_at: captured_at,
      activity_level: activity_level,
      mouse_clicks: mouse_clicks,
      keystrokes: keystrokes,
      current_window_title: current_window_title,
      current_app_name: current_app_name
    }
  end

  private

  def set_captured_at
    self.captured_at ||= Time.current
  end
end
