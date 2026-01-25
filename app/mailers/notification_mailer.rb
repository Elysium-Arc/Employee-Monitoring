# frozen_string_literal: true

class NotificationMailer < ApplicationMailer
  default from: "notifications@timetrack.example.com"

  # Single email template for all alert types
  # Currently disabled by default - set up structure for future use
  def alert_email(notification)
    @notification = notification
    @recipient = notification.recipient
    @actor = notification.actor

    mail(
      to: @recipient.email,
      subject: notification_subject
    )
  end

  private

  def notification_subject
    case @notification.notification_type
    when "long_idle"
      "[TimeTrack] Long idle period detected"
    when "missed_shift"
      "[TimeTrack] Missed shift alert"
    when "extended_break"
      "[TimeTrack] Extended break detected"
    when "session_auto_ended"
      "[TimeTrack] Session automatically ended"
    when "adjustment_requested"
      "[TimeTrack] Time adjustment request pending"
    when "adjustment_approved"
      "[TimeTrack] Your time adjustment was approved"
    when "adjustment_rejected"
      "[TimeTrack] Your time adjustment was rejected"
    else
      "[TimeTrack] Notification"
    end
  end
end
