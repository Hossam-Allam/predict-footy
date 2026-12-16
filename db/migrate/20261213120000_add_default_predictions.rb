class AddDefaultPredictions < ActiveRecord::Migration[8.0]
  def change
    create_table :default_prediction_settings do |t|
      t.references :user, null: false, index: false, foreign_key: true
      t.boolean :enabled, null: false, default: false
      t.integer :home_score, null: false, default: 0
      t.integer :away_score, null: false, default: 0
      t.datetime :created_at, null: false

      t.index [ :user_id, :created_at ]
      t.check_constraint "home_score >= 0 AND away_score >= 0", name: "default_prediction_scores_non_negative"
    end

    add_column :predictions, :generated_from_default, :boolean, default: false, null: false
    add_column :matches, :default_predictions_applied_at, :datetime
    add_index :matches, [ :season, :scheduled_at ], where: "default_predictions_applied_at IS NULL",
              name: "index_matches_pending_default_predictions"
  end
end
