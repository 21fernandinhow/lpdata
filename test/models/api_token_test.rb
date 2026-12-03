require "test_helper"

class ApiTokenTest < ActiveSupport::TestCase
  setup do
    @user = User.create!(email: "owner@example.com", password: "password123")
  end

  test "issue returns the record and a prefixed token that only its digest is kept for" do
    api_token, token = @user.api_tokens.issue(name: "Script")

    assert api_token.persisted?
    assert token.start_with?(ApiToken::PREFIX)
    assert_equal Digest::SHA256.hexdigest(token), api_token.token_digest
  end

  test "each token is unique" do
    _, first = @user.api_tokens.issue(name: "One")
    _, second = @user.api_tokens.issue(name: "Two")

    assert_not_equal first, second
  end

  test "a name is required" do
    api_token = @user.api_tokens.build(name: " ", token_digest: "digest")

    assert_not api_token.valid?
    assert api_token.errors.added?(:name, :blank)
  end

  test "authenticate returns the owner and records the use" do
    api_token, token = @user.api_tokens.issue(name: "Script")

    freeze_time do
      assert_equal @user, ApiToken.authenticate(token)
      assert_equal Time.current, api_token.reload.last_used_at
    end
  end

  test "authenticate refuses an unknown or blank token" do
    assert_nil ApiToken.authenticate("lpd_unknown")
    assert_nil ApiToken.authenticate("")
    assert_nil ApiToken.authenticate(nil)
  end

  test "authenticate refuses a revoked token" do
    api_token, token = @user.api_tokens.issue(name: "Script")
    api_token.destroy!

    assert_nil ApiToken.authenticate(token)
  end

  test "from_authorization extracts an API token from a Bearer header" do
    assert_equal "lpd_abc", ApiToken.from_authorization("Bearer lpd_abc")
  end

  test "from_authorization ignores a JWT and anything that is not Bearer" do
    assert_nil ApiToken.from_authorization("Bearer eyJhbGciOiJIUzI1NiJ9.e30.sig")
    assert_nil ApiToken.from_authorization("Basic lpd_abc")
    assert_nil ApiToken.from_authorization("")
    assert_nil ApiToken.from_authorization(nil)
  end

  test "deleting the user deletes their tokens" do
    @user.api_tokens.issue(name: "Script")

    @user.destroy!

    assert_equal 0, ApiToken.count
  end
end
