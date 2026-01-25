# frozen_string_literal: true

require "rails_helper"

RSpec.describe Notification, type: :model do
  let(:user) { create(:user) }
  let(:notification) { create(:notification, recipient: user) }

  describe "associations" do
    it { should belong_to(:recipient).class_name("User") }
    it { should belong_to(:actor).class_name("User").optional }
    it { should belong_to(:notifiable).optional }
  end

  describe "validations" do
    it { should validate_presence_of(:notification_type) }
    it { should validate_presence_of(:title) }
    it { should validate_length_of(:title).is_at_most(255) }
    it { should validate_length_of(:message).is_at_most(1000) }
  end

  describe "enums" do
    it do
      should define_enum_for(:notification_type).with_values(
        long_idle: 0,
        missed_shift: 1,
        extended_break: 2,
        session_auto_ended: 3,
        adjustment_requested: 4,
        adjustment_approved: 5,
        adjustment_rejected: 6
      )
    end
  end

  describe "scopes" do
    let!(:unread_notification) { create(:notification, :unread, recipient: user) }
    let!(:read_notification) { create(:notification, :read, recipient: user) }
    let!(:other_user_notification) { create(:notification, recipient: create(:user)) }

    describe ".unread" do
      it "returns only unread notifications" do
        expect(Notification.unread).to include(unread_notification)
        expect(Notification.unread).not_to include(read_notification)
      end
    end

    describe ".read" do
      it "returns only read notifications" do
        expect(Notification.read).to include(read_notification)
        expect(Notification.read).not_to include(unread_notification)
      end
    end

    describe ".for_recipient" do
      it "returns notifications for specific user" do
        expect(Notification.for_recipient(user)).to include(unread_notification, read_notification)
        expect(Notification.for_recipient(user)).not_to include(other_user_notification)
      end
    end

    describe ".alerts" do
      let!(:alert_notification) { create(:notification, :long_idle, recipient: user) }
      let!(:adjustment_notification) { create(:notification, :adjustment_requested, recipient: user) }

      it "returns only alert notifications" do
        expect(Notification.alerts).to include(alert_notification)
        expect(Notification.alerts).not_to include(adjustment_notification)
      end
    end

    describe ".adjustment_related" do
      let!(:alert_notification) { create(:notification, :long_idle, recipient: user) }
      let!(:adjustment_notification) { create(:notification, :adjustment_requested, recipient: user) }

      it "returns only adjustment-related notifications" do
        expect(Notification.adjustment_related).to include(adjustment_notification)
        expect(Notification.adjustment_related).not_to include(alert_notification)
      end
    end
  end

  describe "#read?" do
    it "returns true when read_at is present" do
      notification = create(:notification, :read, recipient: user)
      expect(notification.read?).to be true
    end

    it "returns false when read_at is nil" do
      notification = create(:notification, :unread, recipient: user)
      expect(notification.read?).to be false
    end
  end

  describe "#unread?" do
    it "returns true when read_at is nil" do
      notification = create(:notification, :unread, recipient: user)
      expect(notification.unread?).to be true
    end

    it "returns false when read_at is present" do
      notification = create(:notification, :read, recipient: user)
      expect(notification.unread?).to be false
    end
  end

  describe "#mark_as_read!" do
    let(:notification) { create(:notification, :unread, recipient: user) }

    it "sets read_at to current time" do
      expect { notification.mark_as_read! }.to change { notification.read_at }.from(nil)
      expect(notification.read_at).to be_within(1.second).of(Time.current)
    end

    it "does not update if already read" do
      notification.update!(read_at: 1.hour.ago)
      original_read_at = notification.read_at

      notification.mark_as_read!
      expect(notification.read_at).to eq(original_read_at)
    end
  end

  describe "#mark_as_emailed!" do
    let(:notification) { create(:notification, emailed_at: nil, recipient: user) }

    it "sets emailed_at to current time" do
      expect { notification.mark_as_emailed! }.to change { notification.emailed_at }.from(nil)
      expect(notification.emailed_at).to be_within(1.second).of(Time.current)
    end

    it "does not update if already emailed" do
      notification.update!(emailed_at: 1.hour.ago)
      original_emailed_at = notification.emailed_at

      notification.mark_as_emailed!
      expect(notification.emailed_at).to eq(original_emailed_at)
    end
  end

  describe "#action_path" do
    it "returns work session path for idle notification" do
      work_session = create(:work_session, user: user)
      notification = create(:notification, :long_idle, notifiable: work_session, recipient: user)
      expect(notification.action_path).to eq("/work_sessions/#{work_session.id}")
    end

    it "returns time adjustment path for adjustment notification" do
      adjustment = create(:time_adjustment, user: user)
      notification = create(:notification, :adjustment_requested, notifiable: adjustment, recipient: user)
      expect(notification.action_path).to eq("/time_adjustments/#{adjustment.id}")
    end

    it "returns nil when notifiable is nil" do
      notification = create(:notification, :long_idle, notifiable: nil, recipient: user)
      expect(notification.action_path).to be_nil
    end
  end

  describe "#icon" do
    it "returns correct icon for each notification type" do
      expect(build(:notification, :long_idle).icon).to eq("clock")
      expect(build(:notification, :missed_shift).icon).to eq("calendar-x")
      expect(build(:notification, :extended_break).icon).to eq("coffee")
      expect(build(:notification, :session_auto_ended).icon).to eq("log-out")
      expect(build(:notification, :adjustment_requested).icon).to eq("edit")
      expect(build(:notification, :adjustment_approved).icon).to eq("check-circle")
      expect(build(:notification, :adjustment_rejected).icon).to eq("x-circle")
    end
  end

  describe "#color_class" do
    it "returns correct color class for each notification type" do
      expect(build(:notification, :long_idle).color_class).to eq("text-yellow-600")
      expect(build(:notification, :missed_shift).color_class).to eq("text-red-600")
      expect(build(:notification, :adjustment_approved).color_class).to eq("text-green-600")
      expect(build(:notification, :adjustment_requested).color_class).to eq("text-blue-600")
    end
  end

  describe ".exists_recent?" do
    let!(:recent_notification) { create(:notification, :long_idle, recipient: user, created_at: 30.minutes.ago) }
    let!(:old_notification) { create(:notification, :long_idle, recipient: user, created_at: 2.hours.ago) }

    it "returns true when recent notification exists" do
      expect(Notification.exists_recent?(
        recipient: user,
        notification_type: :long_idle,
        cooldown_hours: 1
      )).to be true
    end

    it "returns false when no recent notification exists" do
      expect(Notification.exists_recent?(
        recipient: user,
        notification_type: :missed_shift,
        cooldown_hours: 1
      )).to be false
    end

    it "respects the cooldown period" do
      # Recent notification is 30 minutes ago, so with 1 hour cooldown it exists
      # But with 15 minute cooldown, it should not be found (30 > 15)
      expect(Notification.exists_recent?(
        recipient: user,
        notification_type: :long_idle,
        cooldown_hours: 0.25 # 15 minutes - recent notification is 30 min ago, outside this window
      )).to be false
    end
  end
end
