# Identifies the caller of an MCP request from the API token in its
# Authorization header, before the transport sees it. There is no login tool:
# every request carries the token. Checking it is one indexed lookup of a
# SHA-256 digest, so there is nothing to cache across the session, and a token
# its owner revokes stops working on the very next request.
class McpAuthentication
  MISSING_TOKEN_MESSAGE =
    "Unauthorized: send an LPData API token in the Authorization header, as `Authorization: Bearer <token>`.".freeze
  INVALID_TOKEN_MESSAGE =
    "Unauthorized: the API token in the Authorization header is invalid or was revoked.".freeze
  UNCONFIRMED_MESSAGE =
    "Unauthorized: confirm the e-mail of this LPData account to keep using it. The confirmation link was sent when the account was created.".freeze

  def initialize(env)
    @authorization = env["HTTP_AUTHORIZATION"].to_s
  end

  # Nil also for the owner of a valid token whom Devise keeps out, such as a
  # user unconfirmed past the seven days (#68), as the REST API does.
  def user
    owner&.active_for_authentication? ? owner : nil
  end

  def error_message
    return MISSING_TOKEN_MESSAGE unless @authorization.start_with?("Bearer ")

    owner ? UNCONFIRMED_MESSAGE : INVALID_TOKEN_MESSAGE
  end

  private

  def owner
    return @owner if defined?(@owner)

    @owner = token && ApiToken.authenticate(token)
  end

  def token
    ApiToken.from_authorization(@authorization)
  end
end
