module Auth
  # Sign up is the API's own: it answers with tokens. The change of e-mail or
  # password (PUT /auth) is Devise's, answering JSON (#68).
  class RegistrationsController < Devise::RegistrationsController
    respond_to :json

    throttle to: 5, within: 1.hour, only: :create

    def create
      user = User.new(user_params)

      if user.save
        render json: {
          user: { id: user.id, email: user.email },
          **TokenIssuer.call(user)
        }, status: :created
      else
        render json: { errors: user.errors.full_messages }, status: :unprocessable_content
      end
    end

    protected

    # Only the access token of a session changes the account: an API token,
    # which machines hold, is refused.
    def authenticate_scope!
      self.resource = warden.authenticate!(:jwt, scope: resource_name)
    end

    # Devise points the caller to its sign in page, which the API does not have.
    def after_update_path_for(_resource)
      nil
    end

    # Devise signs the user in again after a change without a new password,
    # which needs a session the API does not keep.
    def sign_in_after_change_password?
      false
    end

    private

    def user_params
      params.require(:user).permit(:email, :password, :password_confirmation)
    end
  end
end
