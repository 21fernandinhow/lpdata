require "ipaddr"

# Railway's edge proxy is the TCP peer of every request and sends the client IP
# in X-Real-IP (docs.railway.com/networking/public-networking/specs-and-limits).
# This middleware makes that header the request's IP, ahead of
# ActionDispatch::RemoteIp, so request.remote_ip and the per-IP rate limits see
# the client instead of the edge (#17).
#
# X-Forwarded-For and Client-IP are dropped when X-Real-IP is present: they come
# from the client too, and would otherwise win over it. An X-Real-IP that is not
# an IP address is ignored.
#
# Only an edge that sets X-Real-IP itself makes this safe. Behind any other
# proxy, a client could send the header and pick its own IP.
class RailwayClientIp
  def initialize(app)
    @app = app
  end

  def call(env)
    real_ip = env["HTTP_X_REAL_IP"].to_s.strip

    if ip_address?(real_ip)
      env["REMOTE_ADDR"] = real_ip
      env.delete("HTTP_X_FORWARDED_FOR")
      env.delete("HTTP_CLIENT_IP")
    end

    @app.call(env)
  end

  private

  def ip_address?(value)
    IPAddr.new(value)
    true
  rescue IPAddr::Error
    false
  end
end
