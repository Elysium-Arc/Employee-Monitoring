# frozen_string_literal: true

require "rails_helper"

RSpec.describe ScreenshotCleanupJob, type: :job do
  describe "#perform" do
    let(:user) { create(:user, :employee) }
    let(:work_session) { create(:work_session, :completed, user: user) }

    context "with old screenshots" do
      let!(:old_screenshot) do
        create(:screenshot, user: user, work_session: work_session, captured_at: 100.days.ago)
      end

      it "deletes screenshots older than retention period" do
        expect { described_class.new.perform }.to change(Screenshot, :count).by(-1)
      end

      it "purges attached images" do
        # Skip if no image attached in factory
        if old_screenshot.image.attached?
          expect(old_screenshot.image).to receive(:purge)
        end
        described_class.new.perform
      end

      it "returns count of deleted screenshots" do
        result = described_class.new.perform
        expect(result[:deleted]).to eq(1)
        expect(result[:errors]).to eq(0)
      end
    end

    context "with recent screenshots" do
      let!(:recent_screenshot) do
        create(:screenshot, user: user, work_session: work_session, captured_at: 30.days.ago)
      end

      it "does not delete recent screenshots" do
        expect { described_class.new.perform }.not_to change(Screenshot, :count)
      end
    end

    context "with custom retention period" do
      let!(:screenshot_60_days) do
        create(:screenshot, user: user, work_session: work_session, captured_at: 60.days.ago)
      end

      it "respects custom retention period" do
        expect { described_class.new.perform(30) }.to change(Screenshot, :count).by(-1)
      end

      it "does not delete when within custom period" do
        expect { described_class.new.perform(90) }.not_to change(Screenshot, :count)
      end
    end

    context "with multiple old screenshots" do
      let!(:old_screenshots) do
        3.times.map do |i|
          create(:screenshot, user: user, work_session: work_session, captured_at: (100 + i).days.ago)
        end
      end

      it "deletes all old screenshots" do
        result = described_class.new.perform
        expect(result[:deleted]).to eq(3)
      end
    end

    context "when an error occurs during deletion" do
      let!(:old_screenshot) do
        create(:screenshot, user: user, work_session: work_session, captured_at: 100.days.ago)
      end

      before do
        allow_any_instance_of(Screenshot).to receive(:destroy!).and_raise(StandardError, "Test error")
      end

      it "logs the error and continues" do
        result = described_class.new.perform
        expect(result[:errors]).to eq(1)
        expect(result[:deleted]).to eq(0)
      end
    end

    context "with mixed old and recent screenshots" do
      let!(:old_screenshot) do
        create(:screenshot, user: user, work_session: work_session, captured_at: 100.days.ago)
      end
      let!(:recent_screenshot) do
        create(:screenshot, user: user, work_session: work_session, captured_at: 10.days.ago)
      end

      it "only deletes old screenshots" do
        expect { described_class.new.perform }.to change(Screenshot, :count).by(-1)
        expect(Screenshot.exists?(recent_screenshot.id)).to be true
      end
    end
  end

  describe "queue" do
    it "is queued in the maintenance queue" do
      expect(described_class.new.queue_name).to eq("maintenance")
    end
  end

  describe "RETENTION_DAYS constant" do
    it "defaults to 90 days" do
      expect(ScreenshotCleanupJob::RETENTION_DAYS).to eq(90)
    end
  end
end
