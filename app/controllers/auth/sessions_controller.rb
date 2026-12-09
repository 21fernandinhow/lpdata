module Auth
  class SessionsController < ApplicationController
    throttle to: 10, within: 1.minute, only: :create, name: "ip"
    throttle to: 5, within: 1.minute, only: :create, name: "email", by: -> { normalized_email }

    def create
      user = User.find_for_authentication(email: session_params[:email])

      if user&.valid_password?(session_params[:password])
        render json: {
          user: { id: user.id, email: user.email },
          **TokenIssuer.call(user)
        }
      else
        render json: { errors: [ "Invalid email or password" ] }, status: :unauthorized
      end
    end

    def destroy
      refresh_revoked = RefreshToken.revoke(params.require(:refresh_token))
      access_token = request.headers["Authorization"].to_s.delete_prefix("Bearer ")
      access_revoked = access_token.blank? || AccessTokenRevoker.call(access_token)

      if refresh_revoked && access_revoked
        head :no_content
      else
        render json: { errors: [ "Invalid or expired refresh token" ] }, status: :unauthorized
      end
    end

    private

    def session_params
      params.require(:user).permit(:email, :password)
    end

    # The same normalization Devise applies on sign in, so every spelling of an
    # address counts against one budget.
    def normalized_email
      params.dig(:user, :email).to_s.strip.downcase
    end
  end
end
