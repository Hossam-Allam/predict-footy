class User < ApplicationRecord
  devise :database_authenticatable, :registerable,
         :recoverable, :rememberable, :validatable,
         :omniauthable, omniauth_providers: [ :github ]

  has_many :created_leagues, class_name: "League", foreign_key: "owner_id"
  has_many :league_memberships, dependent: :destroy
  has_many :leagues, through: :league_memberships
  has_many :predictions, dependent: :destroy
  has_many :default_prediction_settings, dependent: :delete_all
  has_many :mobile_auth_handoffs, dependent: :destroy

  validates :email, uniqueness: { allow_blank: true }
  validates :name, presence: true, uniqueness: { case_sensitive: false, message: "taken" }

  after_create :join_public_leagues, unless: :bot_strategy?

  def active_for_authentication?
    !bot_strategy? && super
  end

  def send_reset_password_instructions
    super unless bot_strategy?
  end

  def self.from_omniauth(auth)
    user = User.where(bot_strategy: nil).find_or_initialize_by(provider: auth.provider, uid: auth.uid)

    if user.new_record?
      existing_user = User.find_by(email: auth.info.email, bot_strategy: nil)
      if existing_user
        # Merge accounts: Link GitHub credentials to existing user
        existing_user.update!(provider: auth.provider, uid: auth.uid)
        user = existing_user
      else
        # Creating new user with GitHub data
        user.email = auth.info.email || "#{auth.uid}-github@example.com"
        user.password = Devise.friendly_token[0, 20]
        user.name = auth.info.name || "GitHub User #{auth.uid}" # Fallback for name
      end
    end

    user.save
    user
  end

  private

  def join_public_leagues
    [ League.find_by(name: "Worldwide"), BotLeague.league ].compact.each do |league|
      league_memberships.find_or_create_by!(league: league, season: Season.current)
    end
  end
end
