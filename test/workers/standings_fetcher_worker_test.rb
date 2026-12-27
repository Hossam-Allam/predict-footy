require "test_helper"
require "minitest/mock"

class StandingsFetcherWorkerTest < ActiveSupport::TestCase
  test "stores the overall table once per day and preserves it after failed updates" do
    rows = (1..20).map do |rank|
      { "team" => { "name" => "Team #{rank}" }, "position" => rank, "playedGames" => 3 }
    end
    data = { "standings" => [ { "type" => "HOME" }, { "type" => "TOTAL", "table" => rows } ] }
    result = StandingsFetcher.parse(data)
    worker = StandingsFetcherWorker.new
    StandingsFetcher.stub(:fetch, result) { worker.perform }
    record = PremierLeagueStanding.find_by!(season: Prediction::CURRENT_SEASON)
    assert_equal({ "position" => 4, "played" => 3 }, record.teams.fetch("Team 4"))

    StandingsFetcher.stub(:fetch, -> { raise "unavailable" }) do
      worker.perform
      travel 1.day do
        assert_raises(RuntimeError) { worker.perform }
        assert_equal result, record.reload.teams
      end
    end
    rows.pop
    assert_raises(RuntimeError) { StandingsFetcher.parse(data) }
  end
end
