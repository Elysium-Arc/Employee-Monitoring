# frozen_string_literal: true

class DepartmentsController < ApplicationController
  before_action :set_department, only: [ :show, :edit, :update, :destroy ]
  before_action :require_admin!, except: [ :index, :show ]

  def index
    authorize Department
    @departments = policy_scope(Department).includes(:manager).ordered
    @pagy, @departments = pagy(@departments)
  end

  def show
    authorize @department
    @employees = @department.users.active.includes(:department).order(:first_name)
    @projects = @department.projects.includes(:tasks).active.ordered
    @pagy, @employees = pagy(@employees)
  end

  def new
    @department = Department.new
    authorize @department
    @managers = User.active.managers.or(User.active.admins).order(:first_name)
  end

  def create
    @department = Department.new(department_params)
    authorize @department

    if @department.save
      redirect_to @department, notice: "Department was successfully created."
    else
      @managers = User.active.managers.or(User.active.admins).order(:first_name)
      render :new, status: :unprocessable_entity
    end
  end

  def edit
    authorize @department
    @managers = User.active.managers.or(User.active.admins).order(:first_name)
  end

  def update
    authorize @department

    if @department.update(department_params)
      redirect_to @department, notice: "Department was successfully updated."
    else
      @managers = User.active.managers.or(User.active.admins).order(:first_name)
      render :edit, status: :unprocessable_entity
    end
  end

  def destroy
    authorize @department

    if @department.users.any?
      redirect_to @department, alert: "Cannot delete department with employees."
    else
      @department.destroy
      redirect_to departments_url, notice: "Department was successfully deleted."
    end
  end

  private

  def set_department
    @department = Department.find(params[:id])
  end

  def department_params
    params.require(:department).permit(:name, :description, :manager_id)
  end
end
