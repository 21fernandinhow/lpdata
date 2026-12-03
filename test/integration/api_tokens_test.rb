require "test_helper"

class ApiTokensTest < ActionDispatch::IntegrationTest
  PASSWORD = "password123".freeze

  setup do
    @user = User.create!(email: "owner@example.com", password: PASSWORD)
    @access_token = sign_in_as(@user)
  end

  # --- Issuing -------------------------------------------------------------

  test "a signed-in user issues an API token and sees it once" do
    post "/auth/api_tokens",
      params: { api_token: { name: "Claude Code on the laptop" } },
      headers: bearer(@access_token),
      as: :json

    assert_response :created

    api_token = JSON.parse(response.body).fetch("api_token")
    assert api_token.fetch("id").present?
    assert_equal "Claude Code on the laptop", api_token.fetch("name")
    assert api_token.fetch("created_at").present?
    assert_nil api_token.fetch("last_used_at")
    assert api_token.fetch("token").start_with?("lpd_")
  end

  test "the token is not stored in clear" do
    token = issue_api_token(name: "Script")

    stored = ApiToken.sole
    assert_not_includes stored.attributes.values.map(&:to_s), token
  end

  test "issuing without a name is refused" do
    post "/auth/api_tokens",
      params: { api_token: { name: "" } },
      headers: bearer(@access_token),
      as: :json

    assert_response :unprocessable_content
    assert JSON.parse(response.body).fetch("errors").any?
    assert_equal 0, ApiToken.count
  end

  test "issuing without authentication is refused" do
    post "/auth/api_tokens", params: { api_token: { name: "Script" } }, as: :json

    assert_response :unauthorized
    assert_equal 0, ApiToken.count
  end

  # --- Listing -------------------------------------------------------------

  test "the list shows the user's own tokens without the secret" do
    issue_api_token(name: "Mine")
    other = User.create!(email: "other@example.com", password: PASSWORD)
    other.api_tokens.issue(name: "Theirs")

    get "/auth/api_tokens", headers: bearer(@access_token), as: :json

    assert_response :success
    items = JSON.parse(response.body).fetch("api_tokens")
    assert_equal [ "Mine" ], items.map { |item| item.fetch("name") }
    assert_not items.first.key?("token")
  end

  # --- Using ---------------------------------------------------------------

  test "an API token authenticates the REST API" do
    token = issue_api_token(name: "Script")

    get "/auth/me", headers: bearer(token), as: :json

    assert_response :success
    assert_equal @user.email, JSON.parse(response.body).dig("user", "email")
  end

  test "an API token uploads an asset the way the MCP upload command does" do
    token = issue_api_token(name: "Agent")

    post "/assets",
      params: { asset: { file: fixture_file_upload("example.txt", "text/plain") } },
      headers: bearer(token)

    assert_response :created
    assert_equal 1, @user.assets.count
  end

  # What the upload command sends when LPDATA_TOKEN is missing from the shell.
  test "an upload with an empty Bearer token is refused with 401" do
    post "/assets",
      params: { asset: { file: fixture_file_upload("example.txt", "text/plain") } },
      headers: bearer("")

    assert_response :unauthorized
    # get_asset_upload_command tells the agent this message means an empty
    # environment, as opposed to "Invalid or revoked API token".
    assert_includes response.body, "You need to sign in or sign up before continuing"
    assert_equal 0, @user.assets.count
  end

  test "using an API token records when it was last used" do
    token = issue_api_token(name: "Script")

    freeze_time do
      get "/auth/me", headers: bearer(token), as: :json

      assert_equal Time.current, ApiToken.sole.last_used_at
    end
  end

  test "an unknown API token is refused" do
    get "/auth/me", headers: bearer("lpd_not-a-real-token"), as: :json

    assert_response :unauthorized
  end

  test "the access token from sign-in keeps authenticating" do
    get "/auth/me", headers: bearer(@access_token), as: :json

    assert_response :success
  end

  # --- Revoking ------------------------------------------------------------

  test "a revoked API token stops authenticating" do
    token = issue_api_token(name: "Script")
    id = ApiToken.sole.id

    delete "/auth/api_tokens/#{id}", headers: bearer(@access_token), as: :json
    assert_response :no_content

    get "/auth/me", headers: bearer(token), as: :json
    assert_response :unauthorized
  end

  test "a user cannot revoke another user's token" do
    other = User.create!(email: "other@example.com", password: PASSWORD)
    other_token, = other.api_tokens.issue(name: "Theirs")

    delete "/auth/api_tokens/#{other_token.id}", headers: bearer(@access_token), as: :json

    assert_response :not_found
    assert ApiToken.exists?(other_token.id)
  end

  # --- Managing needs the session, not an API token ------------------------

  test "an API token cannot issue, list or revoke API tokens" do
    token = issue_api_token(name: "Leaked")
    id = ApiToken.sole.id

    post "/auth/api_tokens", params: { api_token: { name: "Another" } }, headers: bearer(token), as: :json
    assert_response :forbidden

    get "/auth/api_tokens", headers: bearer(token), as: :json
    assert_response :forbidden

    delete "/auth/api_tokens/#{id}", headers: bearer(token), as: :json
    assert_response :forbidden

    assert_equal [ id ], ApiToken.pluck(:id)
  end

  private

  def sign_in_as(user)
    post "/auth/sign_in", params: { user: { email: user.email, password: PASSWORD } }, as: :json
    JSON.parse(response.body).fetch("access_token")
  end

  def issue_api_token(name:)
    post "/auth/api_tokens", params: { api_token: { name: name } }, headers: bearer(@access_token), as: :json
    JSON.parse(response.body).dig("api_token", "token")
  end

  def bearer(token)
    { "Authorization" => "Bearer #{token}" }
  end
end
