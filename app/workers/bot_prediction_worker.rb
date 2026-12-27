class BotPredictionWorker
  include Sidekiq::Worker

  def perform
    season = Prediction::CURRENT_SEASON
    now = Time.current
    matches = Match.where(status: "TIMED", season: season, scheduled_at: now..(now + 1.hour))
    return unless matches.exists?

    bots = User.where.not(bot_strategy: nil).joins(:league_memberships)
      .where(league_memberships: { season: season }).distinct.pluck(:id, :bot_strategy).to_h
    return if bots.empty?

    teams = PremierLeagueStanding.find_by(season: season)&.teams || {}
    matches.find_each do |match|
      match.with_lock do
        next unless match.status == "TIMED" && match.season == season
        next unless match.scheduled_at && match.scheduled_at <= 1.hour.from_now

        strategy = BotStrategy.new(teams[match.home], teams[match.away])
        existing = match.predictions.where(user_id: bots.keys).pluck(:user_id)
        bots.except(*existing).each do |user_id, key|
          break if match.scheduled_at <= Time.current

          home, away = strategy.predict(key)
          match.predictions.create!(user_id: user_id, season: season, home_score: home, away_score: away)
        end
      end
    end
  end
end
