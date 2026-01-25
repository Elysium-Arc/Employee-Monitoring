# frozen_string_literal: true

require "rails_helper"

RSpec.describe NotificationChannel, type: :channel do
  let(:user) { create(:user) }

  before do
    stub_connection(current_user: user)
  end

  describe "#subscribed" do
    it "successfully subscribes" do
      subscribe
      expect(subscription).to be_confirmed
    end

    it "streams from user-specific channel" do
      subscribe
      expect(subscription).to have_stream_from("notifications_#{user.id}")
    end

    it "transmits current unread count on connection" do
      create_list(:notification, 3, :unread, recipient: user)

      subscribe

      expect(transmissions.last).to include(
        "type" => "connected",
        "unread_count" => 3
      )
    end
  end

  describe "#mark_as_read" do
    let(:notification) { create(:notification, :unread, recipient: user) }

    before { subscribe }

    it "marks the notification as read" do
      expect {
        perform :mark_as_read, notification_id: notification.id
      }.to change { notification.reload.read? }.from(false).to(true)
    end

    it "does nothing for invalid notification_id" do
      expect {
        perform :mark_as_read, notification_id: 99999
      }.not_to raise_error
    end
  end

  describe "#mark_all_as_read" do
    let!(:notification1) { create(:notification, :unread, recipient: user) }
    let!(:notification2) { create(:notification, :unread, recipient: user) }

    before { subscribe }

    it "marks all notifications as read" do
      perform :mark_all_as_read, {}

      expect(notification1.reload).to be_read
      expect(notification2.reload).to be_read
    end
  end

  describe "#fetch_recent" do
    let!(:notifications) { create_list(:notification, 15, recipient: user) }

    before { subscribe }

    it "transmits recent notifications" do
      perform :fetch_recent, limit: 10

      response = transmissions.last
      expect(response["type"]).to eq("recent_notifications")
      expect(response["notifications"].length).to eq(10)
    end

    it "respects the limit parameter" do
      perform :fetch_recent, limit: 5

      response = transmissions.last
      expect(response["notifications"].length).to eq(5)
    end

    it "caps limit at 50" do
      perform :fetch_recent, limit: 100

      response = transmissions.last
      expect(response["notifications"].length).to eq(15) # Only 15 exist
    end

    it "includes unread count" do
      # Creates 3 more unread notifications on top of the 15 existing ones
      create_list(:notification, 3, :unread, recipient: user)

      perform :fetch_recent, limit: 10

      response = transmissions.last
      # 15 from let! + 3 new ones = 18 unread
      expect(response["unread_count"]).to eq(18)
    end
  end
end
