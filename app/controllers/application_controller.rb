class ApplicationController < ActionController::API
  rescue_from ActiveRecord::RecordNotFound do |exception|
    resource = exception.model&.underscore&.humanize || "Resource"
    render json: { error: "#{resource} not found" }, status: :not_found
  end

  # A rate limit that refuses with the API's own 429: a JSON error and a
  # Retry-After of the whole window. The count lives in the cache store, which
  # production keeps in the database, shared by every process and kept across
  # deploys.
  def self.throttle(to:, within:, **options)
    rate_limit(to: to, within: within, with: -> { too_many_requests(within) }, **options)
  end

  private

  def too_many_requests(window)
    response.set_header("Retry-After", window.to_i.to_s)
    render json: { error: "Too many requests" }, status: :too_many_requests
  end
end
