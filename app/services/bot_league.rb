class BotLeague
  NAME = "Bot League"
  OWNER_STRATEGY = "fixed_1_0"
  BOTS = {
    OWNER_STRATEGY => "1-0 Bot",
    "fixed_2_0" => "2-0 Bot",
    "fixed_2_1" => "2-1 Bot",
    "fixed_3_1" => "3-1 Bot",
    "fixed_0_0" => "0-0 Bot",
    "fixed_1_1" => "1-1 Bot",
    "higher_ranked" => "Standings Bot",
    "home_advantage" => "Home Advantage Bot",
    "big_gap" => "Big Gap Bot",
    "random" => "Random Bot"
  }.freeze

  # League names are not unique. Never auto-enroll players in a namesake private league.
  def self.league
    League.find_by(name: NAME, owner: User.where(bot_strategy: OWNER_STRATEGY))
  end

  def self.setup!
    league = User.transaction do
      BOTS.each do |strategy, name|
        User.find_or_create_by!(bot_strategy: strategy) do |bot|
          bot.name = name
          bot.email = "#{strategy}@bots.invalid"
          bot.password = Devise.friendly_token
        end
      end

      owner = User.find_by!(bot_strategy: OWNER_STRATEGY)
      owner.with_lock { owner.created_leagues.find_or_create_by!(name: NAME) }
    end

    # Publish the league before the backfill so new signups can join immediately.
    User.in_batches do |batch|
      memberships = batch.pluck(:id).map do |id|
        { user_id: id, league_id: league.id, season: Season.current, points: 0 }
      end
      LeagueMembership.insert_all(memberships, unique_by: :index_lm_on_user_league_season)
    end
    league
  end
end
