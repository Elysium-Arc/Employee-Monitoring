# frozen_string_literal: true

require "rails_helper"

RSpec.describe NotificationPreference, type: :model do
  let(:user) { create(:user) }
  let(:preference) { create(:notification_preference, user: user) }

  describe "associations" do
    it { should belong_to(:user) }
  end

  describe "validations" do
    subject { create(:notification_preference) }

    it { should validate_uniqueness_of(:user_id) }
    it { should validate_numericality_of(:idle_threshold_minutes).is_greater_than(0).is_less_than_or_equal_to(480) }
    it { should validate_numericality_of(:break_threshold_minutes).is_greater_than(0).is_less_than_or_equal_to(480) }
  end

  describe "#in_app_enabled?" do
    it "returns correct value for each notification type" do
      preference = create(:notification_preference,
        user: user,
        in_app_long_idle: true,
        in_app_missed_shift: false,
        in_app_adjustment_resolved: true
      )

      expect(preference.in_app_enabled?(:long_idle)).to be true
      expect(preference.in_app_enabled?(:missed_shift)).to be false
      expect(preference.in_app_enabled?(:adjustment_approved)).to be true
      expect(preference.in_app_enabled?(:adjustment_rejected)).to be true
    end
  end

  describe "#email_enabled?" do
    it "returns correct value for each notification type" do
      preference = create(:notification_preference,
        user: user,
        email_long_idle: false,
        email_missed_shift: true,
        email_adjustment_resolved: false
      )

      expect(preference.email_enabled?(:long_idle)).to be false
      expect(preference.email_enabled?(:missed_shift)).to be true
      expect(preference.email_enabled?(:adjustment_approved)).to be false
      expect(preference.email_enabled?(:adjustment_rejected)).to be false
    end
  end

  describe "#in_quiet_hours?" do
    context "when quiet hours not set" do
      let(:preference) { create(:notification_preference, user: user, quiet_hours_start: nil, quiet_hours_end: nil) }

      it "returns false" do
        expect(preference.in_quiet_hours?).to be false
      end
    end

    context "when quiet hours are set (normal range)" do
      let(:preference) do
        create(:notification_preference,
          user: user,
          quiet_hours_start: "14:00",
          quiet_hours_end: "16:00"
        )
      end

      it "returns true when current time is within range" do
        travel_to Time.zone.parse("15:00") do
          expect(preference.in_quiet_hours?).to be true
        end
      end

      it "returns false when current time is outside range" do
        travel_to Time.zone.parse("12:00") do
          expect(preference.in_quiet_hours?).to be false
        end
      end
    end

    context "when quiet hours span midnight (overnight range)" do
      let(:preference) do
        create(:notification_preference,
          user: user,
          quiet_hours_start: "22:00",
          quiet_hours_end: "06:00"
        )
      end

      it "returns true when current time is after start" do
        travel_to Time.zone.parse("23:00") do
          expect(preference.in_quiet_hours?).to be true
        end
      end

      it "returns true when current time is before end" do
        travel_to Time.zone.parse("05:00") do
          expect(preference.in_quiet_hours?).to be true
        end
      end

      it "returns false when current time is outside range" do
        travel_to Time.zone.parse("12:00") do
          expect(preference.in_quiet_hours?).to be false
        end
      end
    end
  end

  describe "#should_notify?" do
    let(:preference) do
      create(:notification_preference,
        user: user,
        in_app_long_idle: true,
        email_long_idle: false,
        quiet_hours_start: nil,
        quiet_hours_end: nil
      )
    end

    it "returns true for enabled in-app notification" do
      expect(preference.should_notify?(:long_idle, channel: :in_app)).to be true
    end

    it "returns false for disabled email notification" do
      expect(preference.should_notify?(:long_idle, channel: :email)).to be false
    end

    context "during quiet hours" do
      before do
        preference.update!(quiet_hours_start: "00:00", quiet_hours_end: "23:59")
      end

      it "returns false even if notification type is enabled" do
        expect(preference.should_notify?(:long_idle, channel: :in_app)).to be false
      end
    end
  end

  describe ".for_user" do
    context "when preference exists" do
      let!(:existing_preference) { create(:notification_preference, user: user) }

      it "returns existing preference" do
        expect(NotificationPreference.for_user(user)).to eq(existing_preference)
      end
    end

    context "when preference does not exist" do
      it "creates a new preference with defaults" do
        expect { NotificationPreference.for_user(user) }.to change(NotificationPreference, :count).by(1)
      end

      it "returns the new preference" do
        preference = NotificationPreference.for_user(user)
        expect(preference.user).to eq(user)
        expect(preference.idle_threshold_minutes).to eq(30)
      end
    end
  end
end
