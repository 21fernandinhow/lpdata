# The client IP comes from the X-Real-IP that Railway's edge sets (#17); see
# lib/railway_client_ip.rb.
Rails.application.config.middleware.insert_before ActionDispatch::RemoteIp, RailwayClientIp
