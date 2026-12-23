require "test_helper"

# Sign up stays open (#17), so the address a user gives is confirmed by e-mail
# (#68). The link in the e-mail opens a dashboard page, which confirms through
# the API. Until then the account works for seven days.
class EmailConfirmationTest < ActionDispatch::IntegrationTest
  test "sign up sends a confirmation e-mail that links to the dashboard" do
    sign_up("owner@example.com")

    assert_response :created
    email = ActionMailer::Base.deliveries.last
    assert_equal [ "owner@example.com" ], email.to
    assert_equal [ "nao-responda@lpdata.io" ], email.from
    assert_match %r{https://dashboard\.lpdata\.io/confirm-email\?confirmation_token=\S+}, email.text_part.body.to_s
    assert_match %r{https://dashboard\.lpdata\.io/confirm-email\?confirmation_token=}, email.html_part.body.to_s
  end

  test "the token in the e-mail confirms the address" do
    sign_up("owner@example.com")
    token = confirmation_token_from(ActionMailer::Base.deliveries.last)

    get "/auth/confirmation", params: { confirmation_token: token }, headers: { "Accept" => "application/json" }

    assert_response :success
    assert_equal "owner@example.com", JSON.parse(response.body).fetch("email")
    assert User.find_by!(email: "owner@example.com").confirmed?
  end

  test "an unknown token is refused" do
    get "/auth/confirmation", params: { confirmation_token: "not-a-token" }, headers: { "Accept" => "application/json" }

    assert_response :unprocessable_content
    # Devise answers a failed confirmation with the errors alone, not wrapped.
    assert JSON.parse(response.body).fetch("confirmation_token").present?
  end

  test "resending sends a new confirmation e-mail" do
    sign_up("owner@example.com")
    ActionMailer::Base.deliveries.clear

    post "/auth/confirmation", params: { user: { email: "Owner@Example.com" } }, as: :json

    assert_response :created
    assert_equal [ "owner@example.com" ], ActionMailer::Base.deliveries.last.to
  end

  test "resending does not reveal whether the e-mail has an account" do
    post "/auth/confirmation", params: { user: { email: "missing@example.com" } }, as: :json

    assert_response :created
    assert_empty ActionMailer::Base.deliveries
  end

  test "an unconfirmed user signs in during the first seven days" do
    sign_up("owner@example.com")

    travel 7.days - 1.minute do
      sign_in("owner@example.com")

      assert_response :success
    end
  end

  test "an unconfirmed user cannot sign in after seven days" do
    sign_up("owner@example.com")

    travel 7.days + 1.minute do
      sign_in("owner@example.com")

      assert_response :unauthorized
      assert_equal [ "You have to confirm your email address before continuing." ],
        JSON.parse(response.body).fetch("errors")
    end
  end

  test "an unconfirmed user cannot refresh the session after seven days" do
    sign_up("owner@example.com")
    refresh_token = JSON.parse(response.body).fetch("refresh_token")

    travel 7.days + 1.minute do
      post "/auth/refresh", params: { refresh_token: refresh_token }, as: :json

      assert_response :unauthorized
      assert_equal [ "You have to confirm your email address before continuing." ],
        JSON.parse(response.body).fetch("errors")
    end
  end

  test "an unconfirmed user's API token stops working after seven days" do
    sign_up("owner@example.com")
    _record, raw_api_token = User.find_by!(email: "owner@example.com").api_tokens.issue(name: "CI")

    travel 7.days + 1.minute do
      get "/auth/me", headers: { "Authorization" => "Bearer #{raw_api_token}", "Accept" => "application/json" }

      assert_response :unauthorized
    end
  end

  test "a confirmed user signs in after seven days" do
    sign_up("owner@example.com")
    token = confirmation_token_from(ActionMailer::Base.deliveries.last)
    get "/auth/confirmation", params: { confirmation_token: token }, headers: { "Accept" => "application/json" }

    travel 30.days do
      sign_in("owner@example.com")

      assert_response :success
    end
  end

  private

  def sign_up(email)
    post "/auth/sign_up",
      params: { user: { email: email, password: "password123", password_confirmation: "password123" } },
      as: :json
  end

  def sign_in(email)
    post "/auth/sign_in", params: { user: { email: email, password: "password123" } }, as: :json
  end

  def confirmation_token_from(email)
    email.text_part.body.to_s[/confirmation_token=([^\s&]+)/, 1]
  end
end
