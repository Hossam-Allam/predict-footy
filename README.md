# Footy Predict

Predict Premier League scores, compete with friends in private leagues and track your accuracy throughout the season.

[Open Footy Predict](https://footypredict.up.railway.app/) · [How to play](https://footypredict.up.railway.app/about)

## How to play

1. **Create an account** with your email address or sign in with GitHub.
2. **Make your predictions.** Open an upcoming fixture and enter the home and away scores. Kickoff times appear in your local time zone.
3. **Compete in leagues.** Create a private league and share its invite code, or join a friend's league. Follow your rank on each leaderboard.
4. **Review your results.** Open Predictions to see pending picks, past scores and a breakdown of your accuracy.

### Scoring

You can earn up to three points per match. The table shows how three different predictions score in a **2–1 home win**.

| Your prediction | Result                          | Points |
| --------------- | ------------------------------- | -----: |
| 2–1             | Exact score                     |      3 |
| 1–0             | Correct winner, different score |      1 |
| 1–1             | Incorrect outcome               |      0 |

The same rule applies to draws. Predicting 1–1 when the match ends 2–2 earns one point.

## Profile and default predictions

Your **Profile** shows your prediction count, exact scores and total points for the current season. You can also update your username, email address and password, or open your prediction history.

To save a fallback score for fixtures you miss, open **Profile**, turn on **Use a default prediction**, enter the home and away scores, then select **Save default prediction**.

A pick you make for a specific fixture takes priority. You can change or disable the default for future kickoffs. Predictions made with your saved score appear in your history with a **Default** label.

## Technologies and packages

| Area                    | Technologies and packages                                                                   |
| ----------------------- | ------------------------------------------------------------------------------------------- |
| Web application         | Ruby 3.3.14, Rails 8.1.4.1, Puma and Bootsnap                                               |
| Data and pagination     | PostgreSQL via Active Record and `pg`, with Kaminari for pagination                         |
| Interface               | ERB, custom CSS, Hotwire (`turbo-rails` and `stimulus-rails`) and GSAP for match animations |
| Assets                  | Propshaft and `importmap-rails`                                                             |
| Authentication          | Devise, OmniAuth, `omniauth-github` and `omniauth-rails_csrf_protection`                    |
| Request throttling      | Rack::Attack (`rack-attack`)                                                                |
| Football data           | HTTParty and the football-data.org v4 API for Premier League fixtures and results           |
| Background jobs         | Sidekiq, Redis, `sidekiq-scheduler` and Whenever                                            |
| Email                   | Action Mailer with a [custom Brevo delivery method](lib/brevo_delivery_method.rb)           |
| Development and testing | `dotenv-rails`, Minitest, Capybara and Selenium WebDriver                                   |
| Deployment and CI       | Docker, Railway and GitHub Actions                                                          |

See the [Gemfile](Gemfile) for direct dependencies, [Gemfile.lock](Gemfile.lock) for resolved versions and the [import map](config/importmap.rb) for JavaScript packages.

## Match updates and scoring

The deployed workers run on the `sidekiq` branch. They fetch matches and apply default predictions every five minutes, evaluate results every ten minutes, and generate bot predictions every fifteen minutes. The standings job runs daily at 06:00 UTC. The web app and workers share PostgreSQL and must use the same `CURRENT_SEASON`.

## Bot League

All players compete alongside ten bots on the regular league leaderboard. Everyone starts at zero when enrolled. A prediction counts if the player joined before kickoff, even if they submitted their prediction before joining. The same cutoff applies when correcting scores in any league.

Six bots always pick their namesake scoreline (1–0, 2–0, 2–1, 3–1, 0–0 or 1–1). Random Bot draws each team's score independently from 0 to 3. Three bots use the latest overall Premier League table. The scores below list the home side first.

| Bot | Home ahead by 8+ places | Home ahead by 1–7 | Away ahead by 8+ | Away ahead by 1–7 |
| --- | --- | --- | --- | --- |
| Standings Bot | 1–0 | 1–0 | 0–1 | 0–1 |
| Home Advantage Bot | 1–0 | 1–0 | 1–1 | 1–1 |
| Big Gap Bot | 2–0 | 1–0 | 0–1 | 1–1 |

If a refresh fails, the bots keep using the last successful table for this season. They pick 1–1 if either team is missing, both have yet to play, or their ranks are tied. Picks are saved once in the hour before kickoff.

### Launching Bot League

1. Run `bin/rails db:migrate` from `main` on the shared database before starting either updated service. Deploy the web app.
2. Deploy the `sidekiq` branch with the existing `FOOTBALL_API_KEY` and restart Sidekiq with `config/sidekiq.yml`. Run `bin/rails runner 'StandingsFetcherWorker.new.perform'` there to populate the table before the first predictions.
3. Run `bin/rails bots:setup` from `main` before the first eligible kickoff. This creates the bot accounts, assigns 1-0 Bot as league owner and enrolls existing players. New signups join automatically. Rerunning setup preserves scores and membership dates.
4. If kickoff is less than 15 minutes away, run `bin/rails runner 'BotPredictionWorker.new.perform'` from `sidekiq` to generate picks immediately.

## Tests and code quality

The [GitHub Actions workflow](.github/workflows/ci.yml) runs the Rails test suite, checks Ruby style with RuboCop, scans Rails code with Brakeman and audits JavaScript dependencies.
