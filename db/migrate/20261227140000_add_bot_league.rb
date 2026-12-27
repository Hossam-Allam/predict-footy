class AddBotLeague < ActiveRecord::Migration[8.0]
  def change
    add_column :users, :bot_strategy, :string
    add_index :users, :bot_strategy, unique: true, where: "bot_strategy IS NOT NULL"

    create_table :premier_league_standings do |t|
      t.integer :season, null: false, index: { unique: true }
      t.jsonb :teams, null: false
      t.datetime :fetched_at, null: false
    end
  end
end
