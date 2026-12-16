class DefaultPredictionWorker
  include Sidekiq::Worker

  STARTED_STATUSES = %w[IN_PLAY PAUSED EXTRA_TIME PENALTY_SHOOTOUT FINISHED].freeze
  MANUAL_GRACE_PERIOD = 5.minutes

  def perform
    cutoff = Time.current - MANUAL_GRACE_PERIOD
    first_enabled_at = Match.connection_pool.with_connection do |connection|
      connection.select_value("SELECT MIN(created_at) FROM default_prediction_settings WHERE enabled")
    end
    return unless first_enabled_at

    Match.where(season: Prediction::CURRENT_SEASON, status: STARTED_STATUSES, default_predictions_applied_at: nil)
         .where(scheduled_at: first_enabled_at..cutoff)
         .find_each do |match|
      apply_defaults(match, cutoff)
    end
  end

  private

  def apply_defaults(match, cutoff)
    match.with_lock do
      next if match.default_predictions_applied_at?
      next unless match.season == Prediction::CURRENT_SEASON
      next unless STARTED_STATUSES.include?(match.status) && match.scheduled_at && match.scheduled_at <= cutoff

      applied_at = Time.current
      insert_missing_predictions(match, applied_at)
      match.update!(default_predictions_applied_at: applied_at)
    end
  end

  def insert_missing_predictions(match, applied_at)
    # Choose each user's latest setting before kickoff, then filter out disabled defaults.
    # The unique key preserves existing picks if another process inserts one first.
    sql = <<~SQL
      INSERT INTO predictions (user_id, match_id, season, home_score, away_score,
                               generated_from_default, created_at, updated_at)
      SELECT settings.user_id, :match_id, :season, settings.home_score, settings.away_score,
             TRUE, :applied_at, :applied_at
      FROM (
        SELECT DISTINCT ON (user_id) user_id, enabled, home_score, away_score
        FROM default_prediction_settings
        WHERE created_at < :kickoff
        ORDER BY user_id, created_at DESC, id DESC
      ) settings
      WHERE settings.enabled
        AND NOT EXISTS (
          SELECT 1 FROM predictions
          WHERE match_id = :match_id AND user_id = settings.user_id
        )
      ON CONFLICT (user_id, match_id) DO NOTHING
    SQL

    params = { match_id: match.id, season: match.season, kickoff: match.scheduled_at, applied_at: applied_at }
    Match.connection_pool.with_connection do |connection|
      connection.execute(Match.sanitize_sql_array([ sql, params ]))
    end
  end
end
