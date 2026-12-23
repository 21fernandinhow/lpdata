module Auth
  # Devise's confirmation, answering JSON: GET confirms with the token from the
  # e-mail, POST sends the link again.
  class ConfirmationsController < Devise::ConfirmationsController
    respond_to :json

    throttle to: 10, within: 1.minute, only: :create, name: "ip"
    throttle to: 5, within: 1.minute, only: :create, name: "email", by: -> { normalized_email }

    protected

    # Devise points the caller to the site root, which the API does not serve.
    def after_resending_confirmation_instructions_path_for(_resource_name)
      nil
    end
  end
end
