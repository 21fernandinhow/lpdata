require "test_helper"

# ADR 0005: LPData has no HTML screens, forms or frontend of its own. The
# configuration says so too, so the middleware stack and the loaded frameworks
# carry only what a JSON API uses.
class ApiOnlyTest < ActionDispatch::IntegrationTest
  test "the application is configured as API only" do
    assert Rails.application.config.api_only
  end

  test "the middleware stack has nothing for browser sessions or HTML forms" do
    middleware = Rails.application.middleware.map(&:klass)

    [
      ActionDispatch::Cookies,
      ActionDispatch::Session::CookieStore,
      ActionDispatch::Flash,
      ActionDispatch::ContentSecurityPolicy::Middleware,
      Rack::MethodOverride
    ].each do |unwanted|
      assert_not_includes middleware, unwanted, "#{unwanted} has no use in an API-only application"
    end
  end

  test "frameworks with no use here are not loaded" do
    assert_not defined?(ActionCable), "Action Cable is loaded"
    assert_not defined?(ActionMailbox), "Action Mailbox is loaded"
    assert_not defined?(ActionText), "Action Text is loaded"
  end

  # Active Storage serves asset files through controllers of its own; the
  # public URL has to keep working without the browser middleware.
  test "an asset public URL still serves the file" do
    user = User.create!(email: "owner@example.com", password: "password123")
    asset = user.assets.create!(file: fixture_file_upload("example.txt", "text/plain"))
    public_url = AssetSerializer.call(asset, host: "http://www.example.com").fetch(:public_url)

    get public_url
    follow_redirect! while response.redirect?

    assert_response :success
    assert_equal file_fixture("example.txt").read, response.body
  end
end
