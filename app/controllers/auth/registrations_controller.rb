module Auth
  class RegistrationsController < ApplicationController
    throttle to: 5, within: 1.hour, only: :create

    def create
      user = User.new(user_params)

      if user.save
        render json: {
          user: { id: user.id, email: user.email },
          **TokenIssuer.call(user)
        }, status: :created
      else
        render json: { errors: user.errors.full_messages }, status: :unprocessable_content
      end
    end

    private

    def user_params
      params.require(:user).permit(:email, :password, :password_confirmation)
    end
  end
end
