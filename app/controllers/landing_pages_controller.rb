class LandingPagesController < ApplicationController
  before_action :authenticate_user!, only: %i[create index manage_show update destroy]
  before_action :set_public_landing_page, only: :show
  # Public reads per IP each minute. A browser on one of the landing page
  # allowed_hosts gets the budget of real traffic; every other caller, the
  # default.
  throttle to: 30, within: 1.minute, only: :show, name: "default", unless: :configured_origin?
  throttle to: 1_000, within: 1.minute, only: :show, name: "allowed-origin", if: :configured_origin?

  def create
    landing_page = current_user.landing_pages.new(landing_page_attributes)

    if landing_page.save
      render json: { landing_page: landing_page }, status: :created
    else
      render json: { errors: landing_page.errors.full_messages }, status: :unprocessable_content
    end
  end

  def index
    render json: { landing_pages: current_user.landing_pages }
  end

  def manage_show
    landing_page = current_user.landing_pages.find(params[:id])

    render json: { landing_page: landing_page }
  end

  def update
    landing_page = current_user.landing_pages.find(params[:id])

    if landing_page.update(landing_page_attributes(allow_partial: true))
      render json: { landing_page: landing_page }
    else
      render json: { errors: landing_page.errors.full_messages }, status: :unprocessable_content
    end
  end

  def destroy
    current_user.landing_pages.find(params[:id]).destroy!
    head :no_content
  end

  def show
    render json: @landing_page.current_data
  end

  private

  def landing_page_params
    params.require(:landing_page)
  end

  def landing_page_attributes(allow_partial: false)
    LandingPageAttributeFilter.call(landing_page_params, allow_partial: allow_partial)
  end

  def set_public_landing_page
    @landing_page = LandingPage.find_by!(public_id: params[:public_id])
  end

  def configured_origin?
    origin = request.headers["Origin"]
    return false if origin.blank?

    uri = URI.parse(origin)
    return false if uri.host.blank?

    origin_host = uri.host.downcase
    origin_port = uri.port
    @landing_page.allowed_hosts.any? do |allowed_host|
      allowed_host == origin_host ||
        (allowed_host.exclude?(":") && origin_host.end_with?(".#{allowed_host}")) ||
        allowed_host == "#{origin_host}:#{origin_port}"
    end
  rescue URI::InvalidURIError
    false
  end
end
