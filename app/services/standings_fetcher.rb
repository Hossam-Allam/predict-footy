class StandingsFetcher
  include HTTParty
  base_uri "https://api.football-data.org/v4"

  def self.fetch
    response = get("/competitions/PL/standings",
      headers: { "X-Auth-Token" => ENV.fetch("FOOTBALL_API_KEY") }, timeout: 15)
    raise "Standings request failed (HTTP #{response.code})" unless response.success?

    parse(response.parsed_response)
  end

  def self.parse(data)
    table = data.fetch("standings").find { |entry| entry["type"] == "TOTAL" }
    raise "Missing overall Premier League standings" unless table

    teams = table.fetch("table").to_h do |row|
      name = row.fetch("team").fetch("name")
      position = row.fetch("position")
      played = row.fetch("playedGames")
      unless name.present? && position.is_a?(Integer) && position.between?(1, 20) &&
          played.is_a?(Integer) && played >= 0
        raise "Invalid Premier League standings row"
      end

      [ name, { "position" => position, "played" => played } ]
    end
    raise "Incomplete Premier League standings" unless teams.size == 20

    teams
  end
end
