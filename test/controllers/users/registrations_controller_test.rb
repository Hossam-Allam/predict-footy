require "test_helper"

class Users::RegistrationsControllerTest < ActionDispatch::IntegrationTest
  include Devise::Test::IntegrationHelpers

  self.fixture_table_names = []

  def before_setup
    ActionCable.server.config.cable ||= { "adapter" => "test" }
    super
  end

  setup do
    @user = User.create!(name: "FootyFan", email: "fan@example.com", password: "password123")
  end

  test "sign up labels the name field as username" do
    get new_user_registration_path

    assert_response :success
    assert_select "label[for=user_name]", "Username"
    assert_select "input[name='user[name]'][autocomplete=username]"
  end

  test "sign up displays an error for a taken username" do
    assert_no_difference "User.count" do
      post user_registration_path, params: {
        user: { name: @user.name, email: "other@example.com",
                password: "password123", password_confirmation: "password123" }
      }
    end

    assert_response :unprocessable_entity
    assert_select "#error_explanation li", "Username taken"
  end

  test "profile displays an error and preserves the username when a taken username is submitted" do
    other = User.create!(name: "OtherFan", email: "other@example.com", password: "password123")
    sign_in other, scope: :user

    put user_registration_path, params: { user: { name: @user.name } }

    assert_response :unprocessable_entity
    assert_select ".profile-errors li", "Username taken"
    assert_select "label[for=user_name]", "Username"
    assert_select "input[name='user[name]'][autocomplete=username]"
    assert_select "button", "Save username"
    assert_equal "OtherFan", other.reload.name
  end
end
