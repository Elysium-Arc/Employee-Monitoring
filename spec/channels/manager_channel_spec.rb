# frozen_string_literal: true

require "rails_helper"

RSpec.describe ManagerChannel, type: :channel do
  let(:department) { create(:department) }
  let(:manager) { create(:user, :manager, department: department) }
  let(:admin) { create(:user, :admin) }
  let(:employee) { create(:user, :employee, department: department) }

  describe "manager subscription" do
    before do
      stub_connection current_user: manager
    end

    it "successfully subscribes to department presence" do
      subscribe

      expect(subscription).to be_confirmed
      expect(subscription).to have_stream_from("presence_department_#{department.id}")
      expect(subscription).to have_stream_from("sessions_department_#{department.id}")
    end

    it "does not subscribe to global streams" do
      subscribe

      expect(subscription).not_to have_stream_from("presence_global")
      expect(subscription).not_to have_stream_from("sessions_global")
    end
  end

  describe "admin subscription" do
    before do
      stub_connection current_user: admin
    end

    it "successfully subscribes to global streams" do
      subscribe

      expect(subscription).to be_confirmed
      expect(subscription).to have_stream_from("presence_global")
      expect(subscription).to have_stream_from("sessions_global")
    end
  end

  describe "employee subscription" do
    before do
      stub_connection current_user: employee
    end

    it "rejects subscription for regular employees" do
      subscribe

      expect(subscription).to be_rejected
    end
  end
end
