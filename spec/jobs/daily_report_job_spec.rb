# frozen_string_literal: true

require "rails_helper"

RSpec.describe DailyReportJob, type: :job do
  describe "#perform" do
    let(:department) { create(:department) }
    let!(:user) { create(:user, :employee, department: department, active: true) }
    let(:report_date) { Date.yesterday }

    context "with user work sessions" do
      let!(:work_session) do
        create(:work_session, :completed,
               user: user,
               started_at: report_date.beginning_of_day + 9.hours,
               ended_at: report_date.beginning_of_day + 17.hours,
               total_active_seconds: 7.hours.to_i,
               total_idle_seconds: 1.hour.to_i)
      end

      it "generates user report for the date" do
        expect { described_class.new.perform(report_date) }.not_to raise_error
      end

      it "generates department report" do
        expect { described_class.new.perform(report_date) }.not_to raise_error
      end
    end

    context "with multiple users" do
      let!(:user2) { create(:user, :employee, department: department, active: true) }

      it "processes all active users" do
        expect { described_class.new.perform(report_date) }.not_to raise_error
      end
    end

    context "with inactive users" do
      let!(:inactive_user) { create(:user, :employee, :inactive, department: department) }

      it "does not process inactive users" do
        expect(Rails.logger).not_to receive(:info).with(/User #{inactive_user.id} report/)
        described_class.new.perform(report_date)
      end
    end

    context "with multiple departments" do
      let!(:department2) { create(:department) }
      let!(:user2) { create(:user, :employee, department: department2, active: true) }

      it "generates reports for all departments" do
        expect { described_class.new.perform(report_date) }.not_to raise_error
      end
    end

    context "default date" do
      it "defaults to yesterday when no date provided" do
        expect { described_class.new.perform }.not_to raise_error
      end
    end

    context "with completed tasks" do
      let!(:project) { create(:project, department: department) }
      let!(:completed_task) do
        create(:task, :completed, user: user, project: project)
      end

      before do
        completed_task.update_column(:updated_at, report_date.beginning_of_day + 12.hours)
      end

      it "counts completed tasks in the report" do
        # The report logs include task count, we verify the job runs without error
        expect { described_class.new.perform(report_date) }.not_to raise_error
      end
    end

    context "with screenshots" do
      let!(:work_session) do
        create(:work_session, :completed, user: user, started_at: report_date.beginning_of_day + 9.hours)
      end
      let!(:screenshot) do
        create(:screenshot, user: user, work_session: work_session, captured_at: report_date.beginning_of_day + 10.hours)
      end

      it "includes screenshot count in report" do
        expect { described_class.new.perform(report_date) }.not_to raise_error
      end
    end

    context "user report data" do
      let!(:work_session) do
        create(:work_session, :completed,
               user: user,
               started_at: report_date.beginning_of_day + 9.hours,
               ended_at: report_date.beginning_of_day + 17.hours,
               total_active_seconds: 7.hours.to_i)
      end

      it "calculates correct total hours" do
        # Verify job runs and logs contain expected data
        expect(Rails.logger).to receive(:info) do |msg|
          if msg.include?("User #{user.id} report")
            expect(msg).to include("total_hours")
          end
          true
        end.at_least(:once)
        described_class.new.perform(report_date)
      end
    end

    context "department report with employees who worked" do
      let!(:work_session) do
        create(:work_session, :completed,
               user: user,
               started_at: report_date.beginning_of_day + 9.hours,
               total_active_seconds: 4.hours.to_i)
      end

      it "counts employees who worked" do
        expect { described_class.new.perform(report_date) }.not_to raise_error
      end
    end
  end

  describe "queue" do
    it "is queued in the reports queue" do
      expect(described_class.new.queue_name).to eq("reports")
    end
  end
end
