# frozen_string_literal: true

class NotificationsController < ApplicationController
  before_action :set_notification, only: [ :show, :mark_as_read ]

  def index
    authorize Notification
    @q = policy_scope(Notification).ransack(params[:q])
    @q.sorts = "created_at desc" if @q.sorts.empty?
    @pagy, @notifications = pagy(@q.result, items: 20)

    respond_to do |format|
      format.html
      format.json do
        render json: {
          notifications: @notifications.map { |n| notification_json(n) },
          pagination: pagy_metadata(@pagy)
        }
      end
    end
  end

  def show
    authorize @notification
    @notification.mark_as_read! if @notification.unread?

    respond_to do |format|
      format.html { redirect_to_notifiable }
      format.json { render json: notification_json(@notification) }
    end
  end

  def mark_as_read
    authorize @notification

    NotificationService.mark_as_read(@notification)

    respond_to do |format|
      format.html { redirect_back(fallback_location: notifications_path) }
      format.json { render json: { success: true, unread_count: current_user.unread_notifications_count } }
      format.turbo_stream
    end
  end

  def mark_all_as_read
    authorize Notification

    NotificationService.mark_all_as_read(current_user)

    respond_to do |format|
      format.html do
        flash[:notice] = "All notifications marked as read."
        redirect_to notifications_path
      end
      format.json { render json: { success: true, unread_count: 0 } }
      format.turbo_stream
    end
  end

  # Returns the dropdown partial for the notification bell
  def dropdown
    authorize Notification, :index?
    @notifications = current_user.recent_notifications(10)
    @unread_count = current_user.unread_notifications_count

    render partial: "notifications/dropdown", locals: {
      notifications: @notifications,
      unread_count: @unread_count
    }
  end

  private

  def set_notification
    @notification = Notification.find(params[:id])
  end

  def redirect_to_notifiable
    if @notification.action_path.present?
      redirect_to @notification.action_path
    else
      redirect_to notifications_path
    end
  end

  def notification_json(notification)
    {
      id: notification.id,
      notification_type: notification.notification_type,
      title: notification.title,
      message: notification.message,
      icon: notification.icon,
      color_class: notification.color_class,
      action_path: notification.action_path,
      read: notification.read?,
      created_at: notification.created_at.iso8601,
      time_ago: time_ago_in_words(notification.created_at)
    }
  end

  def time_ago_in_words(time)
    diff = Time.current - time

    if diff < 60
      "just now"
    elsif diff < 3600
      "#{(diff / 60).to_i}m ago"
    elsif diff < 86400
      "#{(diff / 3600).to_i}h ago"
    elsif diff < 604800
      "#{(diff / 86400).to_i}d ago"
    else
      time.strftime("%b %d")
    end
  end
end
