module PredictionsHelper
  SHORT_TEAM_NAMES = {
    "Brighton & Hove Albion FC" => "Brighton",
    "Manchester City FC" => "Man City",
    "Manchester United FC" => "Man United",
    "Newcastle United FC" => "Newcastle",
    "Nottingham Forest FC" => "Nottm Forest",
    "Tottenham Hotspur FC" => "Spurs",
    "Wolverhampton Wanderers FC" => "Wolves"
  }.freeze

  def prediction_team_name(team)
    SHORT_TEAM_NAMES.fetch(team, team)
  end
end
