class My::DefaultPredictionsController < ApplicationController
  before_action :authenticate_user!

  def create
    setting = current_user.default_prediction_settings.build(default_prediction_params)
    profile_path = edit_user_registration_path(anchor: "default-prediction")

    if setting.save
      redirect_to profile_path, flash: { default_prediction_notice: "Default prediction saved." }, status: :see_other
    else
      redirect_to profile_path, alert: setting.errors.full_messages.to_sentence, status: :see_other
    end
  end

  private

  def default_prediction_params
    params.require(:default_prediction).permit(:enabled, :home_score, :away_score)
  end
end
