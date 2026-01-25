# frozen_string_literal: true

class WorkSessionsController < ApplicationController
  before_action :set_work_session, only: %i[show pause resume complete]

  def index
    @q = policy_scope(WorkSession).includes(:user).ransack(params[:q])
    @q.sorts = "started_at desc" if @q.sorts.empty?
    @pagy, @work_sessions = pagy(@q.result, limit: 20)
  end

  def show
    authorize @work_session
    @screenshots = @work_session.screenshots.recent.limit(50)
    @activity_logs = @work_session.activity_logs.recent
    @time_entries = @work_session.task_time_entries.includes(:task)
  end

  def start_new
    if current_user.working?
      @work_session = current_user.ongoing_session
      @work_session.reload
      respond_to do |format|
        format.turbo_stream do
          render turbo_stream: [
            turbo_stream.replace("shift-controls", partial: "work_sessions/shift_controls", locals: { session: @work_session }),
            turbo_stream.replace("shift-controls-navbar", partial: "work_sessions/shift_controls", locals: { session: @work_session, variant: :compact })
          ], status: :unprocessable_entity
        end
        format.json { render json: { error: "Already have an active session" }, status: :unprocessable_entity }
        format.html do
          flash[:alert] = "You already have an active work session."
          redirect_to dashboard_path
        end
      end
      return
    end

    @work_session = current_user.work_sessions.build
    authorize @work_session, :create?

    if @work_session.save
      broadcast_session_event(:started)
      @work_session.reload
      respond_to do |format|
        format.turbo_stream
        format.json { render json: session_json(@work_session), status: :created }
        format.html { redirect_to dashboard_path, notice: "Work session started." }
      end
    else
      respond_to do |format|
        format.turbo_stream do
          render turbo_stream: [
            turbo_stream.replace("shift-controls", partial: "work_sessions/shift_controls", locals: { session: nil }),
            turbo_stream.replace("shift-controls-navbar", partial: "work_sessions/shift_controls", locals: { session: nil, variant: :compact })
          ], status: :unprocessable_entity
        end
        format.json { render json: { error: @work_session.errors.full_messages }, status: :unprocessable_entity }
        format.html do
          flash[:alert] = "Could not start work session."
          redirect_to dashboard_path
        end
      end
    end
  end

  def pause
    authorize @work_session, :update?

    if @work_session.pause!
      broadcast_session_event(:paused)
      @work_session.reload
      respond_to do |format|
        format.turbo_stream
        format.json { render json: session_json(@work_session) }
        format.html { redirect_to dashboard_path, notice: "Session paused." }
      end
    else
      respond_to do |format|
        format.turbo_stream do
          render turbo_stream: [
            turbo_stream.replace("shift-controls", partial: "work_sessions/shift_controls", locals: { session: @work_session }),
            turbo_stream.replace("shift-controls-navbar", partial: "work_sessions/shift_controls", locals: { session: @work_session, variant: :compact })
          ], status: :unprocessable_entity
        end
        format.json { render json: { error: "Could not pause session" }, status: :unprocessable_entity }
        format.html do
          flash[:alert] = "Could not pause session."
          redirect_to dashboard_path
        end
      end
    end
  end

  def resume
    authorize @work_session, :update?

    if @work_session.resume!
      broadcast_session_event(:resumed)
      @work_session.reload
      respond_to do |format|
        format.turbo_stream
        format.json { render json: session_json(@work_session) }
        format.html { redirect_to dashboard_path, notice: "Session resumed." }
      end
    else
      respond_to do |format|
        format.turbo_stream do
          render turbo_stream: [
            turbo_stream.replace("shift-controls", partial: "work_sessions/shift_controls", locals: { session: @work_session }),
            turbo_stream.replace("shift-controls-navbar", partial: "work_sessions/shift_controls", locals: { session: @work_session, variant: :compact })
          ], status: :unprocessable_entity
        end
        format.json { render json: { error: "Could not resume session" }, status: :unprocessable_entity }
        format.html do
          flash[:alert] = "Could not resume session."
          redirect_to dashboard_path
        end
      end
    end
  end

  def complete
    authorize @work_session, :update?

    if @work_session.complete!(notes: params[:notes])
      broadcast_session_event(:completed)
      @work_session.reload
      respond_to do |format|
        format.turbo_stream
        format.json { render json: session_json(@work_session) }
        format.html { redirect_to dashboard_path, notice: "Work session ended." }
      end
    else
      respond_to do |format|
        format.turbo_stream do
          render turbo_stream: [
            turbo_stream.replace("shift-controls", partial: "work_sessions/shift_controls", locals: { session: @work_session }),
            turbo_stream.replace("shift-controls-navbar", partial: "work_sessions/shift_controls", locals: { session: @work_session, variant: :compact })
          ], status: :unprocessable_entity
        end
        format.json { render json: { error: "Could not end session" }, status: :unprocessable_entity }
        format.html do
          flash[:alert] = "Could not end session."
          redirect_to dashboard_path
        end
      end
    end
  end

  def set_work_session
    @work_session = WorkSession.find_by(id: params[:id])

    return if @work_session.present?

    respond_to do |format|
      format.turbo_stream { head :not_found }
      format.json { render json: { error: "Work session not found" }, status: :not_found }
      format.html { redirect_to work_sessions_path, alert: "Work session not found." }
    end
  end

  def session_json(session)
    {
      id: session.id,
      status: session.status,
      started_at: session.started_at,
      ended_at: session.ended_at,
      duration_seconds: session.duration,
      formatted_duration: session.formatted_duration
    }
  end

  def broadcast_session_event(event)
    return unless @work_session

    ActionCable.server.broadcast(
      "session_#{current_user.id}",
      {
        event: event,
        session: session_json(@work_session)
      }
    )

    # Broadcast to manager channel for team visibility
    ActionCable.server.broadcast(
      "manager_#{current_user.department_id}",
      {
        type: "session_update",
        user_id: current_user.id,
        user_name: current_user.full_name,
        event: event,
        session: session_json(@work_session)
      }
    )
  end
end
