require "test_helper"

class BotLeagueTest < ActiveSupport::TestCase
  setup do
    @worldwide = League.create!(name: "Worldwide", owner: users(:one))
    @private = League.create!(name: "Bot League", owner: users(:two))
  end

  test "sets up ten bots and enrolls everyone starting at zero without changing other leagues" do
    league = BotLeague.setup!
    bots = User.where.not(bot_strategy: nil)
    assert_equal 10, bots.count
    assert_equal BotLeague::BOTS, bots.pluck(:bot_strategy, :name).to_h
    assert_equal [ league.id ], LeagueMembership.where(user: bots).distinct.pluck(:league_id)
    assert_equal User.count, league.league_memberships.where(season: Season.current, points: 0).count
    assert_equal 1, league_memberships(:one).reload.points
    assert_empty @private.users

    membership = league.league_memberships.find_by!(user: users(:one))
    membership.update!(points: 9)
    assert_no_difference [ "League.count", "User.count", "LeagueMembership.count" ] do
      assert_equal league, BotLeague.setup!
    end
    assert_equal 9, membership.reload.points
  end

  test "new players join Worldwide and the bot-owned league" do
    league = BotLeague.setup!
    human = User.create!(name: "New player", email: "new@example.com", password: "password123")
    assert_equal [ @worldwide, league ].sort_by(&:id), human.leagues.order(:id).to_a
    assert human.active_for_authentication?
  end

  test "bots cannot log in, reset passwords or link GitHub accounts" do
    bot = BotLeague.setup!.owner
    assert_not bot.active_for_authentication?
    User.send_reset_password_instructions(email: bot.email)
    assert_nil bot.reload.reset_password_token
    auth = OmniAuth::AuthHash.new(provider: "github", uid: "42", info: { email: bot.email, name: "Player" })
    assert_not User.from_omniauth(auth).persisted?
    assert_nil bot.reload.provider
  end

  test "does not convert an existing player with a bot name" do
    users(:one).update!(name: "Random Bot")
    assert_raises(ActiveRecord::RecordInvalid) { BotLeague.setup! }
    assert_empty User.where.not(bot_strategy: nil)
    assert_nil BotLeague.league
  end
end
