# Lets an API token authenticate every endpoint that calls authenticate_user!,
# next to the JWT access token. It runs before the JWT strategy (see the warden
# block in devise.rb) and only claims a Bearer header that carries an API
# token, so a JWT still reaches its own strategy untouched.
#
# Defined as a block so ApiToken is looked up per request, never pinned at boot.
Warden::Strategies.add(:api_token) do
  def valid?
    token.present?
  end

  # Every request carries the token, so nothing goes into the session.
  def store?
    false
  end

  def authenticate!
    user = ApiToken.authenticate(token)
    user ? success!(user) : fail!("Invalid or revoked API token")
  end

  private

  def token
    ApiToken.from_authorization(env["HTTP_AUTHORIZATION"])
  end
end
