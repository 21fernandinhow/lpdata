require_relative "boot"

require "rails"
# Pick the frameworks you want. Action Cable, Action Mailbox and Action Text
# stay out: LPData is API only (ADR 0005) and uses none of them.
require "active_model/railtie"
require "active_job/railtie"
require "active_record/railtie"
require "active_storage/engine"
require "action_controller/railtie"
require "action_mailer/railtie"
require "action_view/railtie"
require "rails/test_unit/railtie"

# Require the gems listed in Gemfile, including any gems
# you've limited to :test, :development, or :production.
Bundler.require(*Rails.groups)

module Lpdata
  class Application < Rails::Application
    # Initialize configuration defaults for originally generated Rails version.
    config.load_defaults 8.0

    # Please, add to the `ignore` list any other `lib` subdirectories that do
    # not contain `.rb` files, or that should not be reloaded or eager loaded.
    # Common ones are `templates`, `generators`, or `middleware`, for example.
    # Loaded once, not reloaded: lib holds RailwayClientIp, which
    # config/initializers/railway_client_ip.rb puts in the middleware stack at
    # boot.
    config.autoload_lib_once(ignore: %w[assets tasks])

    # Configuration for the application, engines, and railties goes here.
    #
    # These settings can be overridden in specific environments using the files
    # in config/environments, which are processed later.
    #
    # config.time_zone = "Central Time (US & Canada)"
    # config.eager_load_paths << Rails.root.join("extras")

    # No HTML screens, forms or frontend of its own (ADR 0005): a JSON API
    # middleware stack, with no cookies, session, flash or method override.
    # If the dashboard moves its refresh token to an httpOnly cookie
    # (lpdata-dashboard#2), add `config.middleware.use ActionDispatch::Cookies`
    # here, declared rather than inherited.
    config.api_only = true

    # The dashboard pages the links in e-mails open (#68).
    config.x.dashboard_url = ENV.fetch("LPDATA_DASHBOARD_URL", "https://dashboard.lpdata.io")
  end
end
