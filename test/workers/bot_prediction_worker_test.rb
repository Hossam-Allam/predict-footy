require "test_helper"

class BotPredictionWorkerTest < ActiveSupport::TestCase
  setup do
    @season = Prediction::CURRENT_SEASON
    @bot = users(:one)
    @bot.update!(bot_strategy: "big_gap")
    league_memberships(:one).update!(season: @season)
    league_memberships(:two).update!(season: @season)
    @match = Match.create!(external_id: 100, season: @season, home: "Home", away: "Away",
      status: "TIMED", scheduled_at: 50.minutes.from_now)
  end

  test "uses the current table and never overwrites picks on repeat runs" do
    table = PremierLeagueStanding.create!(season: @season, fetched_at: Time.current, teams: {
      "Home" => { "position" => 15, "played" => 5 }, "Away" => { "position" => 2, "played" => 5 }
    })
    worker = BotPredictionWorker.new
    assert_difference "Prediction.count", 1 do
      worker.perform
    end
    table.destroy!
    assert_no_difference "Prediction.count" do
      worker.perform
    end
    pick = @match.predictions.sole
    assert_equal @bot, pick.user
    assert_equal @season, pick.season
    assert_equal [ 0, 1 ], [ pick.home_score, pick.away_score ]
  end

  test "skips closed, postponed, distant and out-of-season fixtures" do
    worker = BotPredictionWorker.new
    assert_no_difference "Prediction.count" do
      @match.update!(status: "POSTPONED")
      worker.perform
      @match.update!(status: "TIMED", scheduled_at: 2.hours.from_now)
      worker.perform
      @match.update!(scheduled_at: Time.current)
      worker.perform
      @match.update!(season: @season - 1, scheduled_at: 5.minutes.from_now)
      worker.perform
    end
  end

  test "a delayed result and correction affect only memberships from before kickoff" do
    BotPredictionWorker.new.perform
    before = league_memberships(:one)
    late = LeagueMembership.create!(user: @bot, league: leagues(:two), season: @season,
      created_at: @match.scheduled_at)
    travel 3.hours do
      @match.update!(status: "FINISHED", home_goals: 1, away_goals: 1)
      PredictionEvaluationWorker.new.perform
      assert_equal 4, before.reload.points
      assert_equal 0, late.reload.points

      @match.update!(home_goals: 2, away_goals: 2)
      2.times { PredictionEvaluationWorker.new.perform }
      assert_equal 2, before.reload.points
      assert_equal 0, late.reload.points
    end
  end
end
