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

  def initialize(env)
    @authorization = env["HTTP_AUTHORIZATION"].to_s
  end

  def user
    return @user if defined?(@user)

    @user = token && ApiToken.authenticate(token)
  end

  def error_message
    @authorization.start_with?("Bearer ") ? INVALID_TOKEN_MESSAGE : MISSING_TOKEN_MESSAGE
  end

  private

  def token
    ApiToken.from_authorization(@authorization)
  end
end
