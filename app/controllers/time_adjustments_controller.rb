# frozen_string_literal: true

class TimeAdjustmentsController < ApplicationController
  before_action :set_time_adjustment, only: [ :show, :edit, :update, :destroy, :approve, :reject ]
  before_action :require_manager_or_admin!, only: [ :pending, :approve, :reject ]

  def index
    authorize TimeAdjustment
    @q = policy_scope(TimeAdjustment).includes(:user, :reviewer).ransack(params[:q])
    @q.sorts = "created_at desc" if @q.sorts.empty?
    @pagy, @time_adjustments = pagy(@q.result, items: 20)
  end

  def pending
    authorize TimeAdjustment, :pending?
    @q = current_user.pending_team_adjustments.includes(:user).ransack(params[:q])
    @q.sorts = "created_at asc" if @q.sorts.empty?
    @pagy, @time_adjustments = pagy(@q.result, items: 20)
  end

  def show
    authorize @time_adjustment
  end

  def new
    @time_adjustment = TimeAdjustment.new(
      user: current_user,
      adjustable_type: params[:adjustable_type],
      adjustable_id: params[:adjustable_id]
    )
    authorize @time_adjustment

    prefill_from_adjustable if @time_adjustment.adjustable.present?
  end

  def create
    @time_adjustment = current_user.time_adjustments.build(time_adjustment_params)
    handle_break_adjustable
    authorize @time_adjustment

    if @time_adjustment.save
      NotificationService.notify_adjustment_requested(adjustment: @time_adjustment)

      respond_to do |format|
        format.html do
          flash[:notice] = "Time adjustment request submitted successfully."
          redirect_to @time_adjustment
        end
        format.json { render json: @time_adjustment, status: :created }
      end
    else
      respond_to do |format|
        format.html { render :new, status: :unprocessable_entity }
        format.json { render json: @time_adjustment.errors, status: :unprocessable_entity }
      end
    end
  end

  def edit
    authorize @time_adjustment
  end

  def update
    authorize @time_adjustment

    if @time_adjustment.update(time_adjustment_params)
      respond_to do |format|
        format.html do
          flash[:notice] = "Time adjustment request updated."
          redirect_to @time_adjustment
        end
        format.json { render json: @time_adjustment }
      end
    else
      respond_to do |format|
        format.html { render :edit, status: :unprocessable_entity }
        format.json { render json: @time_adjustment.errors, status: :unprocessable_entity }
      end
    end
  end

  def destroy
    authorize @time_adjustment

    @time_adjustment.destroy

    respond_to do |format|
      format.html do
        flash[:notice] = "Time adjustment request cancelled."
        redirect_to time_adjustments_path
      end
      format.json { head :no_content }
    end
  end

  def approve
    authorize @time_adjustment

    if @time_adjustment.approve!(current_user, notes: params[:notes])
      NotificationService.notify_adjustment_approved(adjustment: @time_adjustment)

      respond_to do |format|
        format.html do
          flash[:notice] = "Time adjustment approved."
          redirect_to pending_time_adjustments_path
        end
        format.json { render json: @time_adjustment }
        format.turbo_stream
      end
    else
      respond_to do |format|
        format.html do
          flash[:alert] = "Failed to approve adjustment."
          redirect_to @time_adjustment
        end
        format.json { render json: { error: "Failed to approve" }, status: :unprocessable_entity }
      end
    end
  end

  def reject
    authorize @time_adjustment

    if @time_adjustment.reject!(current_user, notes: params[:notes])
      NotificationService.notify_adjustment_rejected(adjustment: @time_adjustment)

      respond_to do |format|
        format.html do
          flash[:notice] = "Time adjustment rejected."
          redirect_to pending_time_adjustments_path
        end
        format.json { render json: @time_adjustment }
        format.turbo_stream
      end
    else
      respond_to do |format|
        format.html do
          flash[:alert] = "Failed to reject adjustment."
          redirect_to @time_adjustment
        end
        format.json { render json: { error: "Failed to reject" }, status: :unprocessable_entity }
      end
    end
  end

  private

  def set_time_adjustment
    @time_adjustment = TimeAdjustment.find(params[:id])
  end

  def time_adjustment_params
    params.require(:time_adjustment).permit(
      :adjustment_type,
      :reason,
      :adjustable_type,
      :adjustable_id,
      :requested_started_at,
      :requested_ended_at,
      :requested_duration_seconds,
      :requested_date
    )
  end

  def prefill_from_adjustable
    case @time_adjustment.adjustable
    when WorkSession
      session = @time_adjustment.adjustable
      @time_adjustment.original_started_at = session.started_at
      @time_adjustment.original_ended_at = session.ended_at
      @time_adjustment.original_duration_seconds = session.total_active_seconds
    when WorkBreak
      work_break = @time_adjustment.adjustable
      @time_adjustment.original_started_at = work_break.started_at
      @time_adjustment.original_ended_at = work_break.ended_at
      @time_adjustment.original_duration_seconds = work_break.duration
    end
  end

  def handle_break_adjustable
    # Handle the break_id from the form for modify_break_duration
    if params[:time_adjustment][:break_id].present?
      @time_adjustment.adjustable_type = "WorkBreak"
      @time_adjustment.adjustable_id = params[:time_adjustment][:break_id]
    end
  end
end
