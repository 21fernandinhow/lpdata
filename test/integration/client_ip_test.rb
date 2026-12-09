require "test_helper"

# Behind Railway the TCP peer is the edge proxy, so every client would share one
# IP and one rate limit budget. The edge sends the client IP in X-Real-IP, and
# the per-IP limits count by it (#17).
class ClientIpTest < ActionDispatch::IntegrationTest
  test "rate limits count by the client IP in X-Real-IP, not by the proxy" do
    10.times { sign_in(real_ip: "203.0.113.1") }

    sign_in(real_ip: "203.0.113.2")
    assert_response :unauthorized

    sign_in(real_ip: "203.0.113.1")
    assert_response :too_many_requests
  end

  test "X-Forwarded-For does not change the client IP when X-Real-IP is present" do
    10.times { |attempt| sign_in(real_ip: "203.0.113.1", forwarded_for: "198.51.100.#{attempt}") }

    sign_in(real_ip: "203.0.113.1", forwarded_for: "198.51.100.99")

    assert_response :too_many_requests
  end

  test "an X-Real-IP that is not an IP address is ignored" do
    10.times { sign_in(real_ip: "not-an-ip") }

    sign_in(real_ip: "also-not-an-ip")

    assert_response :too_many_requests
  end

  private

  def sign_in(real_ip:, forwarded_for: nil)
    headers = { "X-Real-IP" => real_ip }
    headers["X-Forwarded-For"] = forwarded_for if forwarded_for

    post "/auth/sign_in",
      params: { user: { email: "#{SecureRandom.hex(4)}@example.com", password: "wrong-password" } },
      headers: headers,
      env: { "REMOTE_ADDR" => "10.0.0.1" },
      as: :json
  end
end
