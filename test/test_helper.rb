ENV["RAILS_ENV"] ||= "test"
ENV["LPDATA_CORS_ORIGINS"] ||= "https://app.example.com"
require_relative "../config/environment"
require "rails/test_help"
require_relative "support/mcp_test_helper"

module ActiveSupport
  class TestCase
    # Run tests in parallel with specified workers
    parallelize(workers: :number_of_processors)

    # Setup all fixtures in test/fixtures/*.yml for all tests in alphabetical order.
    fixtures :all

    # Rate limits count in the cache store; every test starts with no requests
    # counted.
    setup { Rails.cache.clear }

    # Add more helper methods to be used by all tests here...
  end
end
