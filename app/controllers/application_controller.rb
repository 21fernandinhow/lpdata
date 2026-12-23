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

  # The same normalization Devise applies on sign in, so every spelling of an
  # address counts against one rate limit budget.
  def normalized_email
    params.dig(:user, :email).to_s.strip.downcase
  end

  # A user Devise keeps out, such as one unconfirmed past the seven days (#68),
  # gets no tokens.
  def refuse_inactive(user)
    message = I18n.t("devise.failure.#{user.inactive_message}")
    render json: { errors: [ message ] }, status: :unauthorized
  end

  def too_many_requests(window)
    response.set_header("Retry-After", window.to_i.to_s)
    render json: { error: "Too many requests" }, status: :too_many_requests
  end
end
