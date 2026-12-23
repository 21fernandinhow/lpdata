module Auth
  # Devise's password reset, answering JSON: POST sends the link, PUT sets the
  # new password with the token from the e-mail.
  class PasswordsController < Devise::PasswordsController
    respond_to :json

    throttle to: 10, within: 1.minute, only: :create, name: "ip"
    throttle to: 5, within: 1.minute, only: :create, name: "email", by: -> { normalized_email }

    protected

    # Devise points the caller to its sign in page, which the API does not have.
    def after_resetting_password_path_for(_resource)
      nil
    end
  end
end
