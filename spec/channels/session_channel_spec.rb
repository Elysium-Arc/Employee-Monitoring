# frozen_string_literal: true

require "rails_helper"

RSpec.describe SessionChannel, type: :channel do
  let(:department) { create(:department) }
  let(:user) { create(:user, department: department) }
  let(:work_session) { create(:work_session, :active, user: user) }

  before do
    stub_connection current_user: user
  end

  describe "#subscribed" do
    it "successfully subscribes to session channels" do
      subscribe

      expect(subscription).to be_confirmed
      expect(subscription).to have_stream_from("session_#{user.id}")
      expect(subscription).to have_stream_from("sessions_global")
      expect(subscription).to have_stream_from("sessions_department_#{department.id}")
    end

    it "subscribes without department stream when user has no department" do
      user.update!(department: nil)
      subscribe

      expect(subscription).to be_confirmed
      expect(subscription).to have_stream_from("session_#{user.id}")
      expect(subscription).to have_stream_from("sessions_global")
    end
  end

  describe "#shift_started" do
    before do
      work_session
      subscribe
    end

    it "broadcasts shift_started event" do
      expect {
        perform :shift_started, {}
      }.to have_broadcasted_to("sessions_global")
    end

    it "broadcasts to department channel" do
      expect {
        perform :shift_started, {}
      }.to have_broadcasted_to("sessions_department_#{department.id}")
    end
  end

  describe "#shift_paused" do
    before do
      work_session.pause!
      subscribe
    end

    it "broadcasts shift_paused event for paused session" do
      expect {
        perform :shift_paused, {}
      }.to have_broadcasted_to("sessions_global")
    end

    it "does not broadcast for active session" do
      work_session.resume!

      expect {
        perform :shift_paused, {}
      }.not_to have_broadcasted_to("sessions_global")
    end
  end

  describe "#shift_resumed" do
    before do
      work_session
      subscribe
    end

    it "broadcasts shift_resumed event for active session" do
      expect {
        perform :shift_resumed, {}
      }.to have_broadcasted_to("sessions_global")
    end

    it "does not broadcast for paused session" do
      work_session.pause!

      expect {
        perform :shift_resumed, {}
      }.not_to have_broadcasted_to("sessions_global")
    end
  end

  describe "#shift_ended" do
    before do
      work_session
      subscribe
    end

    it "broadcasts shift_ended event" do
      expect {
        perform :shift_ended, {}
      }.to have_broadcasted_to("sessions_global")
    end
  end
end
