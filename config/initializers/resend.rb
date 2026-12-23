# The key the :resend delivery method sends with. Without it a delivery raises;
# the test environment delivers with :test and never reads it.
Resend.api_key = ENV["RESEND_API_KEY"]
