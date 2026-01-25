# frozen_string_literal: true

require "rails_helper"

RSpec.describe NotificationPolicy, type: :policy do
  let(:user) { create(:user) }
  let(:other_user) { create(:user) }
  let(:user_notification) { create(:notification, recipient: user) }
  let(:other_notification) { create(:notification, recipient: other_user) }

  describe "#index?" do
    it "allows any user to view notifications index" do
      policy = described_class.new(user, Notification)
      expect(policy.index?).to be true
    end
  end

  describe "#show?" do
    it "allows user to view their own notification" do
      policy = described_class.new(user, user_notification)
      expect(policy.show?).to be true
    end

    it "denies user from viewing other user's notification" do
      policy = described_class.new(user, other_notification)
      expect(policy.show?).to be false
    end
  end

  describe "#mark_as_read?" do
    it "allows user to mark their own notification as read" do
      policy = described_class.new(user, user_notification)
      expect(policy.mark_as_read?).to be true
    end

    it "denies user from marking other user's notification as read" do
      policy = described_class.new(user, other_notification)
      expect(policy.mark_as_read?).to be false
    end
  end

  describe "#mark_all_as_read?" do
    it "allows any user to mark all their notifications as read" do
      policy = described_class.new(user, Notification)
      expect(policy.mark_all_as_read?).to be true
    end
  end

  describe "Scope" do
    let!(:user_notification1) { create(:notification, recipient: user) }
    let!(:user_notification2) { create(:notification, recipient: user) }
    let!(:other_user_notification) { create(:notification, recipient: other_user) }

    it "returns only user's own notifications" do
      scope = Pundit.policy_scope(user, Notification)
      expect(scope).to include(user_notification1, user_notification2)
      expect(scope).not_to include(other_user_notification)
    end
  end
end
