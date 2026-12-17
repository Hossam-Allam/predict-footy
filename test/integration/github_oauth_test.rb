require "test_helper"

class GithubOauthTest < ActionDispatch::IntegrationTest
  test "GitHub authorization and callback use the credentials for the request host" do
    Dotenv.modify("GITHUB_KEY" => "original-id", "GITHUB_SECRET" => "original-secret",
                  "GITHUB_NEW_KEY" => "new-id", "GITHUB_NEW_SECRET" => "new-secret") do
      https!
      assert_github_credentials "footypredict.up.railway.app", "new-id", "new-secret"
      assert_github_credentials "predict-footy-production.up.railway.app", "original-id", "original-secret"
    end
  end

  private

  def assert_github_credentials(host, client_id, secret)
    host! host
    post user_github_omniauth_authorize_path
    assert_response :redirect
    redirect = URI.parse(response.location)
    assert_equal "github.com", redirect.host
    params = Rack::Utils.parse_query(redirect.query)
    assert_equal client_id, params["client_id"]
    assert_equal "https://#{host}/users/auth/github/callback", params["redirect_uri"]

    # Exercise callback setup without exchanging a code with GitHub.
    get user_github_omniauth_callback_path, params: { state: params.fetch("state"), error: "access_denied" }
    assert_equal :access_denied, request.env["omniauth.error.type"]
    client = request.env.fetch("omniauth.strategy").client
    assert_equal client_id, client.id
    assert_equal secret, client.secret
  end
end
