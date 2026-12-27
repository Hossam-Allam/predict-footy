namespace :bots do
  desc "Create the Bot League and enroll all users for the current season"
  task setup: :environment do
    league = BotLeague.setup!
    puts "#{league.name} is ready for season #{Season.current} (league #{league.id})."
  end
end
