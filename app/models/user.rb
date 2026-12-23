class User < ApplicationRecord
    devise :database_authenticatable, :registerable, :validatable,
      :confirmable, :recoverable,
      :jwt_authenticatable, jwt_revocation_strategy: JwtDenylist

    has_many :refresh_tokens, dependent: :destroy
    has_many :api_tokens, dependent: :destroy
    has_many :landing_pages, dependent: :destroy
    has_many :assets, dependent: :destroy

    # Every password change ends the sessions: a reset by e-mail and a change by
    # the user alike (#68). Access tokens already issued last until they expire.
    after_update :revoke_refresh_tokens, if: :saved_change_to_encrypted_password?

    private

    def revoke_refresh_tokens
      refresh_tokens.where(revoked_at: nil).update_all(revoked_at: Time.current)
    end
end
