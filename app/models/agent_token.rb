class AgentToken < ApplicationRecord
  # Associations
  belongs_to :user

  # Validations
  validates :token_digest, presence: true, uniqueness: true
  validates :device_name, length: { maximum: 100 }

  # Scopes
  scope :active, -> { where(revoked_at: nil) }
  scope :revoked, -> { where.not(revoked_at: nil) }
  scope :recently_used, -> { where("last_used_at > ?", 24.hours.ago) }
  scope :stale, -> { active.where("last_used_at < ? OR last_used_at IS NULL", 30.days.ago) }

  # Class methods
  def self.find_by_token(token)
    return nil if token.blank?

    token_digest = Digest::SHA256.hexdigest(token)
    active.find_by(token_digest: token_digest)
  end

  def self.authenticate(token)
    agent_token = find_by_token(token)
    return nil unless agent_token
    return nil unless agent_token.user.active?

    agent_token.touch_last_used!
    agent_token.user
  end

  # Instance methods
  def revoke!
    update!(revoked_at: Time.current)
  end

  def revoked?
    revoked_at.present?
  end

  def touch_last_used!
    update_column(:last_used_at, Time.current)
  end

  def last_used_description
    return "Never used" unless last_used_at

    if last_used_at > 1.hour.ago
      "Active now"
    elsif last_used_at > 24.hours.ago
      "Used today"
    elsif last_used_at > 7.days.ago
      "Used this week"
    else
      "Last used #{last_used_at.strftime('%b %d, %Y')}"
    end
  end

  def display_name
    device_name.presence || "Token ##{id}"
  end
end
