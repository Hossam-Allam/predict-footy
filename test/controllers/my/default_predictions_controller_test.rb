require "test_helper"

class My::DefaultPredictionsControllerTest < ActionDispatch::IntegrationTest
  include Devise::Test::IntegrationHelpers

  self.fixture_table_names = []

  def before_setup
    ActionCable.server.config.cable ||= { "adapter" => "test" }
    super
  end

  setup do
    @user = User.create!(name: "Default Picker", email: "default@example.com", password: "password123")
  end

  test "requires sign in to set a default" do
    assert_no_difference "DefaultPredictionSetting.count" do
      post my_default_prediction_path, params: { default_prediction: { enabled: "1", home_score: "2", away_score: "1" } }
    end

    assert_redirected_to new_user_session_path
  end

  test "records score and opt-out changes while preserving history" do
    sign_in @user, scope: :user

    post my_default_prediction_path, params: { default_prediction: { enabled: "1", home_score: "0", away_score: "0" } }

    assert_redirected_to edit_user_registration_path(anchor: "default-prediction")
    follow_redirect!
    assert_select "#default-prediction [role=status]", "Default prediction saved."
    assert_select "input[name='default_prediction[enabled]'][checked]"

    post my_default_prediction_path, params: { default_prediction: { enabled: "0", home_score: "2", away_score: "1" } }

    assert_equal [ [ false, 2, 1 ], [ true, 0, 0 ] ],
                 @user.default_prediction_settings.latest_first.pluck(:enabled, :home_score, :away_score)
    follow_redirect!
    assert_select "input[name='default_prediction[enabled]'][checked]", count: 0
  end

  test "rejects invalid scores" do
    sign_in @user, scope: :user

    assert_no_difference "DefaultPredictionSetting.count" do
      post my_default_prediction_path, params: { default_prediction: { enabled: "1", home_score: "-1", away_score: "1.5" } }
    end

    follow_redirect!
    assert_select "#default-prediction [role=alert]"
  end

  test "labels a default pick in prediction history" do
    sign_in @user, scope: :user
    [ false, true ].each_with_index do |generated, index|
      match = Match.create!(external_id: index + 1, status: "TIMED", scheduled_at: 1.day.from_now,
                            home: "Arsenal FC", away: "Chelsea FC")
      @user.predictions.create!(match: match, generated_from_default: generated)
    end

    get my_predictions_path(prediction_type: "unscored")

    assert_response :success
    assert_select ".match", count: 2
    assert_select ".match-default", text: "Default", count: 1
  end

  test "accepts a manual draw during the grace period and rejects one after it closes" do
    sign_in @user, scope: :user
    during_grace = Match.create!(external_id: 1, status: "TIMED", scheduled_at: 3.minutes.ago)
    after_grace = Match.create!(external_id: 2, status: "TIMED", scheduled_at: 6.minutes.ago)
    scores = { prediction: { home_score: "0", away_score: "0" } }

    assert_difference "Prediction.count", 1 do
      post match_predictions_path(during_grace), params: scores
    end

    assert_no_difference "Prediction.count" do
      post match_predictions_path(after_grace), params: scores,
           headers: { "Accept" => "text/vnd.turbo-stream.html" }
    end
    assert_response :unprocessable_entity
    assert_select ".prediction-errors", "Predictions are closed for this match"
  end
end
