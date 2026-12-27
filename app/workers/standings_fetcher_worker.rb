class StandingsFetcherWorker
  include Sidekiq::Worker
  sidekiq_options retry: false

  def perform
    season = Prediction::CURRENT_SEASON
    return if PremierLeagueStanding.exists?(season: season, fetched_at: Time.current.all_day)

    teams = StandingsFetcher.fetch
    PremierLeagueStanding.upsert(
      { season: season, teams: teams, fetched_at: Time.current }, unique_by: :season
    )
  end
end
