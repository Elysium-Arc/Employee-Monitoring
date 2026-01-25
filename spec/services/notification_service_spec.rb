# frozen_string_literal: true

require "rails_helper"

RSpec.describe NotificationService, type: :service do
  let(:department) { create(:department, :with_manager) }
  let(:manager) { department.manager }
  let(:employee) { create(:user, :employee, department: department) }

  before do
    # Create default notification preferences
    create(:notification_preference, user: manager)
    create(:notification_preference, user: employee)
  end

  describe ".create_notification" do
    it "creates a notification" do
      expect {
        NotificationService.create_notification(
          recipient: manager,
          notification_type: :long_idle,
          title: "Test notification",
          message: "Test message"
        )
      }.to change(Notification, :count).by(1)
    end

    it "broadcasts via ActionCable" do
      expect(ActionCable.server).to receive(:broadcast).with(
        "notifications_#{manager.id}",
        hash_including(type: "new_notification")
      )

      NotificationService.create_notification(
        recipient: manager,
        notification_type: :long_idle,
        title: "Test notification"
      )
    end

    it "returns the created notification" do
      notification = NotificationService.create_notification(
        recipient: manager,
        notification_type: :long_idle,
        title: "Test notification"
      )
      expect(notification).to be_a(Notification)
      expect(notification).to be_persisted
    end

    context "when notification type is disabled" do
      before do
        manager.notification_preference.update!(in_app_long_idle: false)
      end

      it "returns nil and does not create notification" do
        result = NotificationService.create_notification(
          recipient: manager,
          notification_type: :long_idle,
          title: "Test notification"
        )
        expect(result).to be_nil
      end
    end

    context "when duplicate notification exists within cooldown" do
      before do
        create(:notification, :long_idle, recipient: manager, created_at: 30.minutes.ago)
      end

      it "returns nil to avoid duplicates" do
        result = NotificationService.create_notification(
          recipient: manager,
          notification_type: :long_idle,
          title: "Test notification"
        )
        expect(result).to be_nil
      end
    end
  end

  describe ".notify_long_idle" do
    let(:work_session) { create(:work_session, :active, user: employee) }

    it "creates notification for manager" do
      expect {
        NotificationService.notify_long_idle(
          employee: employee,
          idle_minutes: 35,
          work_session: work_session
        )
      }.to change(Notification, :count).by(1)
    end

    it "sets correct notification attributes" do
      notification = NotificationService.notify_long_idle(
        employee: employee,
        idle_minutes: 35,
        work_session: work_session
      )

      expect(notification.recipient).to eq(manager)
      expect(notification.actor).to eq(employee)
      expect(notification.notification_type).to eq("long_idle")
      expect(notification.notifiable).to eq(work_session)
      expect(notification.metadata["idle_minutes"]).to eq(35)
    end

    it "returns nil when employee has no manager" do
      employee_no_dept = create(:user, :employee, department: nil)
      create(:notification_preference, user: employee_no_dept)

      result = NotificationService.notify_long_idle(
        employee: employee_no_dept,
        idle_minutes: 35,
        work_session: work_session
      )
      expect(result).to be_nil
    end
  end

  describe ".notify_missed_shift" do
    it "creates notification for manager" do
      expected_time = Time.current.change(hour: 9, min: 0)

      expect {
        NotificationService.notify_missed_shift(
          employee: employee,
          expected_time: expected_time
        )
      }.to change(Notification, :count).by(1)
    end

    it "includes expected time in message" do
      expected_time = Time.current.change(hour: 9, min: 0)

      notification = NotificationService.notify_missed_shift(
        employee: employee,
        expected_time: expected_time
      )

      expect(notification.message).to include(expected_time.strftime("%H:%M"))
    end
  end

  describe ".notify_extended_break" do
    let(:work_session) { create(:work_session, :active, user: employee) }
    let(:work_break) { create(:work_break, :active, work_session: work_session) }

    it "creates notification for manager" do
      expect {
        NotificationService.notify_extended_break(
          employee: employee,
          break_minutes: 65,
          work_break: work_break
        )
      }.to change(Notification, :count).by(1)
    end
  end

  describe ".notify_session_auto_ended" do
    let(:work_session) { create(:work_session, :completed, user: employee) }

    it "creates notification for both employee and manager" do
      expect {
        NotificationService.notify_session_auto_ended(
          employee: employee,
          work_session: work_session
        )
      }.to change(Notification, :count).by(2)
    end

    it "notifies the employee" do
      NotificationService.notify_session_auto_ended(
        employee: employee,
        work_session: work_session
      )

      employee_notification = Notification.find_by(recipient: employee, notification_type: :session_auto_ended)
      expect(employee_notification).to be_present
    end

    it "notifies the manager" do
      NotificationService.notify_session_auto_ended(
        employee: employee,
        work_session: work_session
      )

      manager_notification = Notification.find_by(recipient: manager, notification_type: :session_auto_ended)
      expect(manager_notification).to be_present
    end
  end

  describe ".notify_adjustment_requested" do
    let(:adjustment) { create(:time_adjustment, :pending, user: employee) }

    it "notifies the department manager" do
      expect {
        NotificationService.notify_adjustment_requested(adjustment: adjustment)
      }.to change { Notification.where(recipient: manager).count }.by(1)
    end

    it "notifies all admins" do
      admin = create(:user, :admin)
      create(:notification_preference, user: admin)

      NotificationService.notify_adjustment_requested(adjustment: adjustment)

      admin_notification = Notification.find_by(recipient: admin, notification_type: :adjustment_requested)
      expect(admin_notification).to be_present
    end
  end

  describe ".notify_adjustment_approved" do
    let(:adjustment) { create(:time_adjustment, :approved, user: employee, reviewer: manager) }

    it "notifies the employee" do
      notification = NotificationService.notify_adjustment_approved(adjustment: adjustment)

      expect(notification.recipient).to eq(employee)
      expect(notification.actor).to eq(manager)
      expect(notification.notification_type).to eq("adjustment_approved")
    end
  end

  describe ".notify_adjustment_rejected" do
    let(:adjustment) do
      create(:time_adjustment, :rejected, user: employee, reviewer: manager, reviewer_notes: "Not enough evidence")
    end

    it "notifies the employee" do
      notification = NotificationService.notify_adjustment_rejected(adjustment: adjustment)

      expect(notification.recipient).to eq(employee)
      expect(notification.notification_type).to eq("adjustment_rejected")
    end

    it "includes reviewer notes in message" do
      notification = NotificationService.notify_adjustment_rejected(adjustment: adjustment)
      expect(notification.message).to include("Not enough evidence")
    end
  end

  describe ".mark_as_read" do
    let(:notification) { create(:notification, :unread, recipient: manager) }

    it "marks notification as read" do
      NotificationService.mark_as_read(notification)
      expect(notification.reload).to be_read
    end

    it "broadcasts read status via ActionCable" do
      expect(ActionCable.server).to receive(:broadcast).with(
        "notifications_#{manager.id}",
        hash_including(type: "notification_read")
      )

      NotificationService.mark_as_read(notification)
    end
  end

  describe ".mark_all_as_read" do
    let!(:notification1) { create(:notification, :unread, recipient: manager) }
    let!(:notification2) { create(:notification, :unread, recipient: manager) }
    let!(:other_notification) { create(:notification, :unread, recipient: employee) }

    it "marks all user notifications as read" do
      NotificationService.mark_all_as_read(manager)

      expect(notification1.reload).to be_read
      expect(notification2.reload).to be_read
    end

    it "does not affect other users notifications" do
      NotificationService.mark_all_as_read(manager)
      expect(other_notification.reload).not_to be_read
    end

    it "broadcasts unread count via ActionCable" do
      expect(ActionCable.server).to receive(:broadcast).with(
        "notifications_#{manager.id}",
        hash_including(type: "unread_count_updated", unread_count: 0)
      )

      NotificationService.mark_all_as_read(manager)
    end
  end
end
