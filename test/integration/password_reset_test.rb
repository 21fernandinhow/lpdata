require "test_helper"

# A user who forgot the password asks for a reset link by e-mail (#68). The
# link opens a dashboard page, which sets the new password through the API.
class PasswordResetTest < ActionDispatch::IntegrationTest
  setup do
    @user = User.create!(email: "owner@example.com", password: "password123", confirmed_at: Time.current)
  end

  test "asking for a reset sends an e-mail that links to the dashboard" do
    post "/auth/password", params: { user: { email: " Owner@Example.com " } }, as: :json

    assert_response :created
    email = ActionMailer::Base.deliveries.last
    assert_equal [ "owner@example.com" ], email.to
    assert_equal [ "nao-responda@lpdata.io" ], email.from
    assert_match %r{https://dashboard\.lpdata\.io/reset-password\?reset_password_token=\S+}, email.text_part.body.to_s
    assert_match %r{https://dashboard\.lpdata\.io/reset-password\?reset_password_token=}, email.html_part.body.to_s
  end

  test "asking for a reset does not reveal whether the e-mail has an account" do
    post "/auth/password", params: { user: { email: "missing@example.com" } }, as: :json

    assert_response :created
    assert_empty ActionMailer::Base.deliveries
  end

  test "the token in the e-mail sets a new password and notifies the user" do
    token = request_reset_token

    reset_password(token, "new-password456")

    assert_response :no_content
    assert_equal [ "owner@example.com" ], ActionMailer::Base.deliveries.last.to
    post "/auth/sign_in", params: { user: { email: "owner@example.com", password: "new-password456" } }, as: :json
    assert_response :success
  end

  test "resetting the password ends every session" do
    post "/auth/sign_in", params: { user: { email: "owner@example.com", password: "password123" } }, as: :json
    refresh_token = JSON.parse(response.body).fetch("refresh_token")

    reset_password(request_reset_token, "new-password456")

    post "/auth/refresh", params: { refresh_token: refresh_token }, as: :json
    assert_response :unauthorized
  end

  test "an unknown token is refused" do
    reset_password("not-a-token", "new-password456")

    assert_response :unprocessable_content
    assert JSON.parse(response.body).dig("errors", "reset_password_token").present?
  end

  test "a token is refused after six hours" do
    token = request_reset_token

    travel 6.hours + 1.minute do
      reset_password(token, "new-password456")

      assert_response :unprocessable_content
    end
  end

  test "a token works only once" do
    token = request_reset_token
    reset_password(token, "new-password456")

    reset_password(token, "other-password789")

    assert_response :unprocessable_content
  end

  test "resetting the password does not sign in" do
    reset_password(request_reset_token, "new-password456")

    assert_empty response.body
    assert_nil response.headers["Authorization"]
  end

  private

  def request_reset_token
    post "/auth/password", params: { user: { email: "owner@example.com" } }, as: :json
    ActionMailer::Base.deliveries.last.text_part.body.to_s[/reset_password_token=([^\s&]+)/, 1]
  end

  def reset_password(token, password)
    put "/auth/password", params: {
      user: { reset_password_token: token, password: password, password_confirmation: password }
    }, as: :json
  end
end
