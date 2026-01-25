# frozen_string_literal: true

require "rails_helper"

RSpec.describe PresenceChannel, type: :channel do
  let(:user) { create(:user, :with_department) }
  let(:work_session) { create(:work_session, :active, user: user) }

  before do
    stub_connection current_user: user
  end

  describe "#subscribed" do
    it "successfully subscribes to presence channels" do
      subscribe

      expect(subscription).to be_confirmed
      expect(subscription).to have_stream_from("presence_#{user.id}")
      expect(subscription).to have_stream_from("presence_global")
    end
  end

  describe "#unsubscribed" do
    it "broadcasts offline status when unsubscribed" do
      subscribe

      expect {
        subscription.unsubscribe_from_channel
      }.to have_broadcasted_to("presence_global")
    end
  end

  describe "#update_status" do
    before { subscribe }

    it "broadcasts online status" do
      expect {
        perform :update_status, status: "online"
      }.to have_broadcasted_to("presence_global")
    end

    it "broadcasts idle status" do
      expect {
        perform :update_status, status: "idle"
      }.to have_broadcasted_to("presence_global")
    end

    it "broadcasts away status" do
      expect {
        perform :update_status, status: "away"
      }.to have_broadcasted_to("presence_global")
    end

    it "ignores invalid status" do
      expect {
        perform :update_status, status: "invalid"
      }.not_to have_broadcasted_to("presence_global")
    end
  end

  describe "#heartbeat" do
    before do
      work_session
      subscribe
    end

    it "broadcasts online status for low idle time" do
      expect {
        perform :heartbeat, idle_seconds: 30
      }.to have_broadcasted_to("presence_global")
    end

    it "broadcasts idle status for medium idle time" do
      expect {
        perform :heartbeat, idle_seconds: 150
      }.to have_broadcasted_to("presence_global")
    end

    it "broadcasts away status for high idle time" do
      expect {
        perform :heartbeat, idle_seconds: 400
      }.to have_broadcasted_to("presence_global")
    end

    it "creates an activity log" do
      expect {
        perform :heartbeat, idle_seconds: 30
      }.to change(ActivityLog, :count).by(1)
    end

    it "does nothing without an active session" do
      work_session.complete!

      expect {
        perform :heartbeat, idle_seconds: 30
      }.not_to change(ActivityLog, :count)
    end
  end
end
