# frozen_string_literal: true

class AgentTokensController < ApplicationController
  before_action :set_user
  before_action :set_agent_token, only: [ :destroy, :revoke ]

  def index
    authorize AgentToken.new(user: @user)
    @agent_tokens = @user.agent_tokens.order(created_at: :desc)
  end

  def create
    @agent_token = @user.agent_tokens.build
    authorize @agent_token

    token = @user.generate_agent_token!(device_name: params[:device_name])

    respond_to do |format|
      format.html do
        flash[:notice] = "Token generated successfully. Copy it now, it won't be shown again: #{token}"
        redirect_to user_agent_tokens_path(@user)
      end
      format.json { render json: { token: token }, status: :created }
    end
  end

  def destroy
    authorize @agent_token
    @agent_token.destroy
    redirect_to user_agent_tokens_path(@user), notice: "Token deleted."
  end

  def revoke
    authorize @agent_token
    @agent_token.revoke!
    redirect_to user_agent_tokens_path(@user), notice: "Token revoked."
  end

  private

  def set_user
    @user = User.find(params[:user_id])
  end

  def set_agent_token
    @agent_token = @user.agent_tokens.find(params[:id])
  end
end
