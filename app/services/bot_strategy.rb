class BotStrategy
  BIG_GAP = 8

  def initialize(home, away)
    @home = home
    @away = away
  end

  def predict(strategy)
    case strategy
    when /\Afixed_(\d+)_(\d+)\z/
      [ $1.to_i, $2.to_i ]
    when "random"
      [ rand(0..3), rand(0..3) ]
    when "higher_ranked", "home_advantage", "big_gap"
      standings_prediction(strategy)
    else
      raise ArgumentError, "Unknown bot strategy: #{strategy}"
    end
  end

  private

  def standings_prediction(strategy)
    return [ 1, 1 ] unless @home && @away
    return [ 1, 1 ] if @home.fetch("played").zero? && @away.fetch("played").zero?

    # Lower position numbers are better. A positive gap favors the home side.
    gap = @away.fetch("position") - @home.fetch("position")
    return [ 1, 1 ] if gap.zero?

    case strategy
    when "higher_ranked"
      gap.positive? ? [ 1, 0 ] : [ 0, 1 ]
    when "home_advantage"
      gap.positive? ? [ 1, 0 ] : [ 1, 1 ]
    when "big_gap"
      if gap.positive?
        gap >= BIG_GAP ? [ 2, 0 ] : [ 1, 0 ]
      else
        gap.abs >= BIG_GAP ? [ 0, 1 ] : [ 1, 1 ]
      end
    end
  end
end
