require "test_helper"

class BotStrategyTest < ActiveSupport::TestCase
  def predict(key, home, away)
    BotStrategy.new({ "position" => home, "played" => 12 },
      { "position" => away, "played" => 12 }).predict(key)
  end

  test "big gap uses the eight-place threshold in both directions" do
    assert_equal [ 2, 0 ], predict("big_gap", 2, 10)
    assert_equal [ 1, 0 ], predict("big_gap", 2, 9)
    assert_equal [ 0, 1 ], predict("big_gap", 10, 2)
    assert_equal [ 1, 1 ], predict("big_gap", 9, 2)
  end

  test "standings backs the higher team while home advantage never backs the visitor" do
    assert_equal [ 1, 0 ], predict("higher_ranked", 2, 8)
    assert_equal [ 0, 1 ], predict("higher_ranked", 8, 2)
    assert_equal [ 1, 0 ], predict("home_advantage", 2, 8)
    assert_equal [ 1, 1 ], predict("home_advantage", 8, 2)
  end

  test "missing teams, ties and opening fixtures fall back to a draw" do
    %w[higher_ranked home_advantage big_gap].each do |key|
      assert_equal [ 1, 1 ], BotStrategy.new(nil, nil).predict(key)
      assert_equal [ 1, 1 ], predict(key, 2, 2)
      assert_equal [ 1, 1 ], BotStrategy.new({ "played" => 0 }, { "played" => 0 }).predict(key)
    end
  end

  test "fixed and random scores work without standings" do
    strategy = BotStrategy.new(nil, nil)
    [ [ 1, 0 ], [ 2, 0 ], [ 2, 1 ], [ 3, 1 ], [ 0, 0 ], [ 1, 1 ] ].each do |score|
      assert_equal score, strategy.predict("fixed_#{score.join('_')}")
    end
    assert strategy.predict("random").all? { |score| (0..3).cover?(score) }
  end
end
