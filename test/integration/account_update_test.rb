require "test_helper"

# A signed-in user changes the e-mail or the password with PUT /auth, giving
# the current password (#68). A new e-mail only takes effect once confirmed.
class AccountUpdateTest < ActionDispatch::IntegrationTest
  setup do
    @user = User.create!(email: "owner@example.com", password: "password123", confirmed_at: Time.current)
    post "/auth/sign_in", params: { user: { email: "owner@example.com", password: "password123" } }, as: :json
    tokens = JSON.parse(response.body)
    @access_token = tokens.fetch("access_token")
    @refresh_token = tokens.fetch("refresh_token")
    ActionMailer::Base.deliveries.clear
  end

  test "changing the password notifies the user and ends every session" do
    update_account(password: "new-password456", password_confirmation: "new-password456", current_password: "password123")

    assert_response :no_content
    assert_equal [ "owner@example.com" ], ActionMailer::Base.deliveries.last.to
    post "/auth/refresh", params: { refresh_token: @refresh_token }, as: :json
    assert_response :unauthorized
    post "/auth/sign_in", params: { user: { email: "owner@example.com", password: "new-password456" } }, as: :json
    assert_response :success
  end

  test "a wrong current password is refused" do
    update_account(password: "new-password456", password_confirmation: "new-password456", current_password: "wrong")

    assert_response :unprocessable_content
    assert JSON.parse(response.body).dig("errors", "current_password").present?
    assert @user.reload.valid_password?("password123")
  end

  test "a new e-mail takes effect only once confirmed" do
    update_account(email: "new@example.com", current_password: "password123")

    assert_response :no_content
    assert_equal "owner@example.com", @user.reload.email
    notice, confirmation = ActionMailer::Base.deliveries.partition { |email| email.to == [ "owner@example.com" ] }
    assert_match "new@example.com", notice.sole.text_part.body.to_s
    token = confirmation.sole.text_part.body.to_s[/confirmation_token=([^\s&]+)/, 1]
    assert_equal [ "new@example.com" ], confirmation.sole.to

    get "/auth/confirmation", params: { confirmation_token: token }, headers: { "Accept" => "application/json" }

    assert_response :success
    assert_equal "new@example.com", @user.reload.email
  end

  test "an API token cannot change the account" do
    _record, api_token = @user.api_tokens.issue(name: "CI")

    put "/auth",
      params: { user: { password: "new-password456", password_confirmation: "new-password456", current_password: "password123" } },
      headers: { "Authorization" => "Bearer #{api_token}" },
      as: :json

    assert_response :unauthorized
    assert @user.reload.valid_password?("password123")
  end

  test "changing the account requires authentication" do
    put "/auth", params: { user: { email: "new@example.com", current_password: "password123" } }, as: :json

    assert_response :unauthorized
  end

  private

  def update_account(**attributes)
    put "/auth",
      params: { user: attributes },
      headers: { "Authorization" => "Bearer #{@access_token}" },
      as: :json
  end
end
