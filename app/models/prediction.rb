class Prediction < ApplicationRecord
  belongs_to :user
  belongs_to :match

  validates :match_id, presence: true, uniqueness: { scope: :user_id }

  validate :match_must_be_upcoming, on: [ :create, :update ], if: -> {
    will_save_change_to_home_score? || will_save_change_to_away_score?
  }

  scope :scored, -> {
    where.not(points_awarded: nil).order(created_at: :desc)
  }

  scope :unscored, -> {
    where(points_awarded: nil).order(created_at: :desc)
  }

  CURRENT_SEASON = ENV.fetch("CURRENT_SEASON", 2027).to_i

  def evaluate
    return unless match.status == "FINISHED"
    return unless season == CURRENT_SEASON

    new_points = calculate_points
    return if points_awarded == new_points

    transaction do
      if points_awarded.nil?
        update!(points_awarded: new_points)
        adjust_league_points!(new_points) if new_points != 0
      else
        reevaluate_prediction!(new_points)
      end
    end
  end

  def self.evaluate_all
    joins(:match)
      .where(season: CURRENT_SEASON, matches: { status: "FINISHED" })
      .includes(:match)
      .find_each(&:evaluate)
  end

  private

  def match_must_be_upcoming
    return if match.blank?
    # require the match to be "TIMED" (hasn't started) & we also check date and time jic now
    unless match.status == "TIMED" && match.scheduled_at > Time.current - 5.minutes
      errors.add(:base, "Predictions are closed for this match")
    end
  end

  # Calculate the points based on current match and prediction data
  def calculate_points
    actual_home   = match.home_goals.to_i
    actual_away   = match.away_goals.to_i
    predicted_home = home_score.to_i
    predicted_away = away_score.to_i

    if predicted_home == actual_home && predicted_away == actual_away
      3
    elsif outcome_correct?(predicted_home, predicted_away, actual_home, actual_away)
      1
    else
      0
    end
  end

  # Re-Adjusting the points and update the user's league scores accordingly.
  def reevaluate_prediction!(new_points)
    difference = new_points - points_awarded
    adjust_league_points!(difference)
    update!(points_awarded: new_points)
  end

  def adjust_league_points!(delta)
    # Use the same eligibility cutoff for delayed evaluations and score corrections.
    LeagueMembership.where(user_id: user_id, season: CURRENT_SEASON)
      .where("created_at < ?", match.scheduled_at).each do |membership|
      membership.increment!(:points, delta)
    end
  end

  def outcome_correct?(predicted_home, predicted_away, actual_home, actual_away)
    predicted_outcome = outcome(predicted_home, predicted_away)
    actual_outcome = outcome(actual_home, actual_away)
    predicted_outcome == actual_outcome
  end

  def outcome(home, away)
    return :draw if home == away
    home > away ? :home : :away
  end
end
