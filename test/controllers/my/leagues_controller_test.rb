require "test_helper"

class My::LeaguesControllerTest < ActionDispatch::IntegrationTest
  include Devise::Test::IntegrationHelpers

  setup do
    sign_in users(:one)
  end

  test "lists the user's leagues" do
    get my_leagues_path
    assert_response :success
    assert_select "a[href=?]", my_league_path(leagues(:one)), leagues(:one).name
    assert_select "a[href=?]", my_league_path(leagues(:two)), count: 0
  end

  test "shows the league" do
    get my_league_path(leagues(:one))
    assert_response :success
    assert_select "h1", leagues(:one).name
  end

  test "shows the new league form" do
    get new_my_league_path
    assert_response :success
    assert_select "form[action=?]", my_leagues_path
  end

  test "creates a league and joins the owner" do
    assert_difference "League.count", 1 do
      post my_leagues_path, params: { league: { name: "Weekend League" } }
    end
    assert_redirected_to my_leagues_path
    league = users(:one).created_leagues.find_by!(name: "Weekend League")
    assert league.league_memberships.exists?(user: users(:one), season: Season.current)
  end
end
