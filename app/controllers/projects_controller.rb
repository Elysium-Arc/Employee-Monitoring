# frozen_string_literal: true

class ProjectsController < ApplicationController
  before_action :set_project, only: [ :show, :edit, :update, :destroy ]

  def index
    @projects = policy_scope(Project).includes(:department).order(:name)

    @projects = @projects.where(status: params[:status]) if params[:status].present?
    @projects = @projects.where(department_id: params[:department_id]) if params[:department_id].present?

    @pagy, @projects = pagy(@projects)
  end

  def show
    authorize @project
    @tasks = @project.tasks.includes(:user).order(priority: :desc, due_date: :asc)
    @pagy, @tasks = pagy(@tasks, limit: 10)
  end

  def new
    @project = Project.new
    authorize @project
    @departments = policy_scope(Department).ordered
  end

  def create
    @project = Project.new(project_params)
    authorize @project

    if @project.save
      redirect_to @project, notice: "Project was successfully created."
    else
      @departments = policy_scope(Department).ordered
      render :new, status: :unprocessable_entity
    end
  end

  def edit
    authorize @project
    @departments = policy_scope(Department).ordered
  end

  def update
    authorize @project

    if @project.update(project_params)
      redirect_to @project, notice: "Project was successfully updated."
    else
      @departments = policy_scope(Department).ordered
      render :edit, status: :unprocessable_entity
    end
  end

  def destroy
    authorize @project
    @project.destroy
    redirect_to projects_url, notice: "Project was successfully deleted."
  end

  private

  def set_project
    @project = Project.find(params[:id])
  end

  def project_params
    params.require(:project).permit(:name, :description, :department_id, :status, :deadline)
  end
end
