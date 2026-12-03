module Auth
  # Managing API tokens takes the access token from sign-in. An API token is
  # refused here, so a leaked one cannot issue more tokens for itself or hide by
  # revoking the others.
  class ApiTokensController < ApplicationController
    before_action :refuse_api_token
    before_action :authenticate_user!

    def index
      api_tokens = current_user.api_tokens.order(:created_at)
      render json: { api_tokens: api_tokens.map { |api_token| serialized(api_token) } }
    end

    def create
      api_token, token = current_user.api_tokens.issue(name: api_token_params[:name])

      if api_token.persisted?
        render json: { api_token: serialized(api_token).merge(token: token) }, status: :created
      else
        render json: { errors: api_token.errors.full_messages }, status: :unprocessable_content
      end
    end

    def destroy
      current_user.api_tokens.find(params[:id]).destroy!
      head :no_content
    end

    private

    def refuse_api_token
      return unless ApiToken.from_authorization(request.authorization)

      render json: { errors: [ "API tokens cannot manage API tokens; use the access token from sign-in" ] },
        status: :forbidden
    end

    def api_token_params
      params.require(:api_token).permit(:name)
    end

    def serialized(api_token)
      api_token.slice(:id, :name, :created_at, :last_used_at)
    end
  end
end
