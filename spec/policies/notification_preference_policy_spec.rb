# frozen_string_literal: true

require "rails_helper"

RSpec.describe NotificationPreferencePolicy, type: :policy do
  let(:user) { create(:user) }
  let(:other_user) { create(:user) }
  let(:user_preference) { create(:notification_preference, user: user) }
  let(:other_preference) { create(:notification_preference, user: other_user) }

  describe "#show?" do
    it "allows user to view their own preferences" do
      policy = described_class.new(user, user_preference)
      expect(policy.show?).to be true
    end

    it "denies user from viewing other user's preferences" do
      policy = described_class.new(user, other_preference)
      expect(policy.show?).to be false
    end
  end

  describe "#update?" do
    it "allows user to update their own preferences" do
      policy = described_class.new(user, user_preference)
      expect(policy.update?).to be true
    end

    it "denies user from updating other user's preferences" do
      policy = described_class.new(user, other_preference)
      expect(policy.update?).to be false
    end
  end
end
