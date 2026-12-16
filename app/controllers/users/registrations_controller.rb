class Users::RegistrationsController < Devise::RegistrationsController
  def edit
    load_profile
    super
  end

  def update
    super do |user|
      load_profile if user.errors.any?
    end
  end

  protected

  def update_resource(user, params)
    if params.key?(:name) && params.except(:name).empty?
      user.update(name: params[:name])
    else
      super
    end
  end

  def after_update_path_for(user)
    sign_in_after_change_password? ? edit_user_registration_path : super
  end

  private

  def load_profile
    @default_prediction_setting = resource.default_prediction_settings.latest_first.first ||
      resource.default_prediction_settings.build

    counts = resource.predictions.where(season: Season.current).group(:points_awarded).count
    @prediction_stats = {
      predictions: counts.values.sum,
      exact_scores: counts.fetch(3, 0),
      points: counts.sum { |points, count| points.to_i * count }
    }
  end
end
