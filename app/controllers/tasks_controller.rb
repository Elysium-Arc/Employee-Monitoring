# frozen_string_literal: true

class TasksController < ApplicationController
  before_action :set_task, only: [ :show, :edit, :update, :destroy, :start_tracking, :stop_tracking, :complete, :assign ]

  def index
    @tasks = policy_scope(Task).includes(:user, :project).order(priority: :desc, due_date: :asc)

    # Filters
    @tasks = @tasks.where(status: params[:status]) if params[:status].present?
    @tasks = @tasks.where(priority: params[:priority]) if params[:priority].present?
    @tasks = @tasks.where(user_id: params[:user_id]) if params[:user_id].present? && policy(Task).assign?
    @tasks = @tasks.where(project_id: params[:project_id]) if params[:project_id].present?

    @pagy, @tasks = pagy(@tasks)
  end

  def show
    authorize @task
    @time_entries = @task.task_time_entries.includes(:user).order(started_at: :desc)
  end

  def new
    @task = Task.new(project_id: params[:project_id])
    authorize @task
    @projects = policy_scope(Project).active.ordered
    @users = policy_scope(User).active
  end

  def create
    @task = Task.new(task_params)
    authorize @task

    if @task.save
      redirect_to @task, notice: "Task was successfully created."
    else
      @projects = policy_scope(Project).active.ordered
      @users = policy_scope(User).active
      render :new, status: :unprocessable_entity
    end
  end

  def edit
    authorize @task
    @projects = policy_scope(Project).active.ordered
    @users = policy_scope(User).active
  end

  def update
    authorize @task

    if @task.update(task_params)
      redirect_to @task, notice: "Task was successfully updated."
    else
      @projects = policy_scope(Project).active.ordered
      @users = policy_scope(User).active
      render :edit, status: :unprocessable_entity
    end
  end

  def destroy
    authorize @task
    @task.destroy
    redirect_to tasks_url, notice: "Task was successfully deleted."
  end

  def start_tracking
    authorize @task, :track_time?

    unless current_work_session&.active?
      flash[:alert] = "You must have an active work session to track time."
      redirect_to @task
      return
    end

    if current_user.tracking_task
      flash[:alert] = "You are already tracking another task. Stop it first."
      redirect_to @task
      return
    end

    @task.start_tracking!(current_work_session)
    redirect_to dashboard_path, notice: "Started tracking: #{@task.title}"
  end

  def stop_tracking
    authorize @task, :track_time?

    if @task.stop_tracking!
      redirect_to dashboard_path, notice: "Stopped tracking: #{@task.title}"
    else
      flash[:alert] = "This task is not being tracked."
      redirect_to @task
    end
  end

  def complete
    authorize @task, :update?

    if @task.complete!
      redirect_to @task, notice: "Task marked as completed."
    else
      flash[:alert] = "Could not complete task."
      redirect_to @task
    end
  end

  def assign
    authorize @task

    user = User.find(params[:user_id])
    @task.assign_to!(user)
    redirect_to @task, notice: "Task assigned to #{user.full_name}."
  end

  private

  def set_task
    @task = Task.find(params[:id])
  end

  def task_params
    params.require(:task).permit(:title, :description, :user_id, :project_id, :status, :priority, :estimated_hours, :due_date)
  end
end
