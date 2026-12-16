require "test_helper"

class SessionsControllerTest < ActionDispatch::IntegrationTest
  test "signs in with an email and password" do
    post user_session_path, params: { user: { email: users(:one).email, password: "password123" } }
    assert_redirected_to root_path
    get edit_user_registration_path
    assert_response :success
  end
end
