require "test_helper"

# The repository is public, so the absence of any limit on the authentication
# endpoints would be public too (#17). Each endpoint refuses a caller that goes
# over its budget with the same 429 the public read uses.
class AuthRateLimitTest < ActionDispatch::IntegrationTest
  setup do
    @user = User.create!(email: "owner@example.com", password: "password123")
  end

  test "sign in allows ten attempts per minute from one IP" do
    10.times do |attempt|
      sign_in("person#{attempt}@example.com", "wrong-password")
      assert_response :unauthorized
    end

    sign_in("owner@example.com", "password123")

    assert_too_many_requests retry_after: 60
  end

  test "sign in allows five attempts per minute for one email, whatever the IP" do
    5.times do |attempt|
      sign_in("owner@example.com", "wrong-password", ip: "203.0.113.#{attempt}")
      assert_response :unauthorized
    end

    sign_in(" Owner@Example.com ", "password123", ip: "203.0.113.99")

    assert_too_many_requests retry_after: 60
  end

  test "the sign in limit of one email does not reach another email" do
    5.times { sign_in("owner@example.com", "wrong-password", ip: "203.0.113.1") }

    sign_in("other@example.com", "wrong-password", ip: "203.0.113.2")

    assert_response :unauthorized
  end

  test "sign up allows five accounts per hour from one IP" do
    5.times do |attempt|
      sign_up("person#{attempt}@example.com")
      assert_response :created
    end

    sign_up("one-more@example.com")

    assert_too_many_requests retry_after: 3600
  end

  test "the sign up limit of one IP does not reach another IP" do
    5.times { |attempt| sign_up("person#{attempt}@example.com", ip: "203.0.113.1") }

    sign_up("one-more@example.com", ip: "203.0.113.2")

    assert_response :created
  end

  test "refresh allows thirty attempts per minute from one IP" do
    30.times do
      post "/auth/refresh", params: { refresh_token: "unknown" }, as: :json
      assert_response :unauthorized
    end

    post "/auth/refresh", params: { refresh_token: "unknown" }, as: :json

    assert_too_many_requests retry_after: 60
  end

  # The two endpoints that send e-mail to any address with an account share the
  # limits of sign in, so neither becomes a way to flood an inbox (#68).
  [ "/auth/confirmation", "/auth/password" ].each do |path|
    test "#{path} allows ten requests per minute from one IP" do
      10.times do |attempt|
        post path, params: { user: { email: "person#{attempt}@example.com" } }, as: :json
        assert_response :created
      end

      post path, params: { user: { email: "owner@example.com" } }, as: :json

      assert_too_many_requests retry_after: 60
    end

    test "#{path} allows five requests per minute for one email, whatever the IP" do
      5.times do |attempt|
        post path, params: { user: { email: "owner@example.com" } }, env: { "REMOTE_ADDR" => "203.0.113.#{attempt}" }, as: :json
        assert_response :created
      end

      post path, params: { user: { email: " Owner@Example.com " } }, env: { "REMOTE_ADDR" => "203.0.113.99" }, as: :json

      assert_too_many_requests retry_after: 60
    end
  end

  private

  def sign_in(email, password, ip: "198.51.100.1")
    post "/auth/sign_in",
      params: { user: { email: email, password: password } },
      env: { "REMOTE_ADDR" => ip },
      as: :json
  end

  def sign_up(email, ip: "198.51.100.1")
    post "/auth/sign_up",
      params: { user: { email: email, password: "password123", password_confirmation: "password123" } },
      env: { "REMOTE_ADDR" => ip },
      as: :json
  end

  def assert_too_many_requests(retry_after:)
    assert_response :too_many_requests
    assert_equal({ "error" => "Too many requests" }, JSON.parse(response.body))
    assert_equal retry_after.to_s, response.headers.fetch("Retry-After")
  end
end
