# frozen_string_literal: true

require "rails_helper"

RSpec.describe "Notifications", type: :request do
  let(:user) { create(:user) }
  let(:other_user) { create(:user) }

  before do
    login_as(user, scope: :user)
  end

  describe "GET /notifications" do
    let!(:notification1) { create(:notification, :long_idle, recipient: user, created_at: 1.hour.ago) }
    let!(:notification2) { create(:notification, :missed_shift, recipient: user, created_at: 2.hours.ago) }
    let!(:other_notification) { create(:notification, recipient: other_user) }

    it "returns a successful response" do
      get notifications_path
      expect(response).to have_http_status(:success)
    end

    it "displays user's notifications" do
      get notifications_path
      expect(response.body).to include(notification1.title)
      expect(response.body).to include(notification2.title)
    end

    it "does not display other user's notifications" do
      get notifications_path
      expect(response.body).not_to include(other_notification.title)
    end

    context "with JSON format" do
      it "returns notifications as JSON" do
        get notifications_path, as: :json
        expect(response).to have_http_status(:success)
        expect(response.content_type).to include("application/json")

        json = JSON.parse(response.body)
        expect(json["notifications"].length).to eq(2)
      end
    end
  end

  describe "GET /notifications/:id" do
    let(:notification) { create(:notification, :unread, recipient: user) }

    it "marks notification as read and redirects" do
      expect {
        get notification_path(notification)
      }.to change { notification.reload.read? }.from(false).to(true)

      expect(response).to have_http_status(:redirect)
    end

    context "when notification belongs to another user" do
      let(:other_notification) { create(:notification, recipient: other_user) }

      it "returns forbidden" do
        get notification_path(other_notification)
        expect(response).to have_http_status(:redirect)
        expect(flash[:alert]).to be_present
      end
    end
  end

  describe "POST /notifications/:id/mark_as_read" do
    let(:notification) { create(:notification, :unread, recipient: user) }

    it "marks notification as read" do
      expect {
        post mark_as_read_notification_path(notification)
      }.to change { notification.reload.read? }.from(false).to(true)
    end

    it "redirects back" do
      post mark_as_read_notification_path(notification)
      expect(response).to have_http_status(:redirect)
    end

    context "with JSON format" do
      it "returns success status" do
        post mark_as_read_notification_path(notification), as: :json
        expect(response).to have_http_status(:success)

        json = JSON.parse(response.body)
        expect(json["success"]).to be true
      end
    end

    context "with turbo_stream format" do
      it "returns turbo stream response" do
        post mark_as_read_notification_path(notification), as: :turbo_stream
        expect(response).to have_http_status(:success)
        expect(response.content_type).to include("text/vnd.turbo-stream.html")
      end
    end
  end

  describe "POST /notifications/mark_all_as_read" do
    let!(:unread1) { create(:notification, :unread, recipient: user) }
    let!(:unread2) { create(:notification, :unread, recipient: user) }
    let!(:other_unread) { create(:notification, :unread, recipient: other_user) }

    it "marks all user's notifications as read" do
      post mark_all_as_read_notifications_path

      expect(unread1.reload).to be_read
      expect(unread2.reload).to be_read
    end

    it "does not mark other user's notifications" do
      post mark_all_as_read_notifications_path
      expect(other_unread.reload).not_to be_read
    end

    it "redirects to notifications index" do
      post mark_all_as_read_notifications_path
      expect(response).to redirect_to(notifications_path)
    end

    context "with JSON format" do
      it "returns success with zero unread count" do
        post mark_all_as_read_notifications_path, as: :json

        json = JSON.parse(response.body)
        expect(json["success"]).to be true
        expect(json["unread_count"]).to eq(0)
      end
    end
  end

  describe "GET /notifications/dropdown" do
    let!(:notifications) { create_list(:notification, 5, recipient: user) }

    it "returns the dropdown partial" do
      get dropdown_notifications_path
      expect(response).to have_http_status(:success)
    end
  end
end
