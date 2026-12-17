require "test_helper"

class PagesControllerTest < ActionDispatch::IntegrationTest
  include Devise::Test::IntegrationHelpers

  test "about explains scoring and directs visitors to sign in" do
    get about_path

    assert_response :success
    assert_select "article h1", "About Footy Predict"
    assert_select "article tbody tr", count: 3
    assert_select "article a[href=?]", new_user_session_path
  end

  test "about links signed-in users to their profile and default prediction settings" do
    sign_in users(:one)
    get pages_about_path

    assert_response :success
    assert_select "article a[href=?]", edit_user_registration_path
    assert_select "article a[href=?]", edit_user_registration_path(anchor: "default-prediction")
  end
end
