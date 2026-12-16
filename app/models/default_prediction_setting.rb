class DefaultPredictionSetting < ApplicationRecord
  belongs_to :user

  validates :home_score, :away_score,
            numericality: { only_integer: true, greater_than_or_equal_to: 0, less_than_or_equal_to: 2_147_483_647 }

  scope :latest_first, -> { order(created_at: :desc, id: :desc) }
end
