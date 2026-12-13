require "test_helper"

class UserTest < ActiveSupport::TestCase
  self.fixture_table_names = []

  setup do
    @user = User.create!(name: "FootyFan", email: "fan@example.com", password: "password123")
  end

  test "rejects a taken username when creating an account" do
    duplicate = User.new(name: @user.name, email: "other@example.com", password: "password123")

    assert_not duplicate.save
    assert_includes duplicate.errors.full_messages, "Username taken"
  end

  test "rejects usernames that differ only in capitalization" do
    duplicate = User.new(name: "footyfan", email: "other@example.com", password: "password123")

    assert_not duplicate.save
    assert_includes duplicate.errors.full_messages, "Username taken"
  end

  test "rejects changing a username to a taken username" do
    other = User.create!(name: "OtherFan", email: "other@example.com", password: "password123")

    assert_not other.update(name: @user.name)
    assert_includes other.errors.full_messages, "Username taken"
    assert_equal "OtherFan", other.reload.name
  end

  test "allows keeping the current username and changing to an available username" do
    assert @user.update(name: @user.name)
    assert @user.update(name: "AvailableFan")
    assert_equal "AvailableFan", @user.reload.name
  end
end
