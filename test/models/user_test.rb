require "test_helper"

class UserTest < ActiveSupport::TestCase
  setup do
    @user = User.create!(email: "owner@example.com", password: "password123", confirmed_at: Time.current)
    @active, = RefreshToken.issue_for(@user)
  end

  test "a password change revokes the active refresh tokens" do
    @user.update!(password: "new-password456")

    assert_not @active.reload.active?
  end

  test "a password change keeps the revocation time of tokens already revoked" do
    revoked_at = 1.day.ago.change(usec: 0)
    revoked, = RefreshToken.issue_for(@user)
    revoked.update!(revoked_at: revoked_at)

    @user.update!(password: "new-password456")

    assert_equal revoked_at, revoked.reload.revoked_at
  end

  test "a change that keeps the password keeps the sessions" do
    @user.update!(email: "new@example.com")

    assert @active.reload.active?
  end

  test "an unconfirmed user is active for seven days" do
    user = User.create!(email: "new@example.com", password: "password123")

    travel(7.days - 1.minute) { assert user.active_for_authentication? }
    travel(7.days + 1.minute) { assert_not user.active_for_authentication? }
  end
end
