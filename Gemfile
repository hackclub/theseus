source "https://rubygems.org"

# Bundle edge Rails instead: gem "rails", github: "rails/rails", branch: "main"
gem "rails", "~> 8.1"
# pin until rails/rails#58601 lands in a release (json 3.0 breaks ActiveSupport::JSON.decode)
gem "json", "< 3"
# The modern asset pipeline for Rails [https://github.com/rails/propshaft]
gem "propshaft"
# Use postgresql as the database for Active Record
gem "pg", "~> 1.1"
# Use the Puma web server [https://github.com/puma/puma]
gem "puma", ">= 5.0"
# Bundle and transpile JavaScript [https://github.com/rails/jsbundling-rails]
# Hotwire's SPA-like page accelerator [https://turbo.hotwired.dev]
gem "turbo-rails"
# Hotwire's modest JavaScript framework [https://stimulus.hotwired.dev]
gem "stimulus-rails"

# Use Active Model has_secure_password [https://guides.rubyonrails.org/active_model_basics.html#securepassword]
# gem "bcrypt", "~> 3.1.7"

# Windows does not include zoneinfo files, so bundle the tzinfo-data gem
gem "tzinfo-data", platforms: %i[ mingw mswin jruby ]

# Use the database-backed adapters for Rails.cache, Active Job, and Action Cable
gem "solid_cache"
gem "solid_queue"
gem "solid_cable"

# Reduces boot times through caching; required in config/boot.rb
gem "bootsnap", require: false

# Deploy this application anywhere as a Docker container [https://kamal-deploy.org]
gem "kamal", require: false

# Add HTTP asset caching/compression and X-Sendfile acceleration to Puma [https://github.com/basecamp/thruster/]
gem "thruster", require: false

# Use Active Storage variants [https://guides.rubyonrails.org/active_storage_overview.html#transforming-images]
# gem "image_processing", "~> 1.2"

group :development, :test do
  # See https://guides.rubyonrails.org/debugging_rails_applications.html#debugging-with-the-debug-gem
  gem "debug", platforms: %i[ mri mingw mswin ], require: "debug/prelude"

  # Static analysis for security vulnerabilities [https://brakemanscanner.org/]
  gem "brakeman", require: false

  # Omakase Ruby styling [https://github.com/rails/rubocop-rails-omakase/]
  gem "rubocop-rails-omakase", require: false
end

group :development do
  # Use console on exceptions pages [https://github.com/rails/web-console]
  gem "web-console"
end

group :test do
  gem "capybara"
  gem "selenium-webdriver"
  gem "rspec-rails"
  gem "factory_bot_rails"
end

gem "foreman", "~> 0.88.1"

gem "dotenv-rails", "~> 3.1"

gem "net-http", "~> 0.6.0"

gem "http", "~> 5.2"

gem "annotaterb", "~> 4.16"

gem "aasm", "~> 5.5"

gem "airctiverecord", "~> 0.2.0"


gem "hashid-rails", "~> 1.4"

gem "csv", "~> 3.3"

gem "faraday", "~> 2.13"

gem "oauth2", "~> 2.0"

gem "omniauth", "~> 2.1"
gem "omniauth_openid_connect", "~> 0.7"

gem "snail", "~> 2.3"

gem "easypost", "~> 7.1"

gem "pundit", "~> 2.5"





gem "jquery-rails", "~> 4.6"



gem "countries", "~> 8.0"

gem "good_job", "~> 4.11"

gem "awesome_print", "~> 1.9"

gem "cocoon", "~> 1.2"


group :development do
  gem "letter_opener_web", "~> 3.0"
end

gem "prawn", "~> 2.5"

gem "usps_intelligent_barcode", "~> 1.0"

gem "rqrcode", "~> 2.2"
gem "chunky_png", "~> 1.4"

gem "kaminari", "~> 1.2"

gem "aws-sdk-s3", require: false

gem "acts-as-taggable-array-on", "~> 0.7.0"

gem "selectize-rails", "~> 0.12.6"

gem "ivymeter", "~> 0.2.0"

gem "slack-notifier", "~> 2.4"

gem "nokogiri", "~> 1.19"

gem "vite_rails", "~> 3.0"
gem "vite_ruby", "~> 3.10.0"

gem "blazer", "~> 3.3"


gem "redis", "~> 5.4"

gem "valid_email2", "~> 7.0"


gem "lockbox", "~> 2.0"

gem "blind_index", "~> 2.7"

gem "ruby-openai", "~> 8.1"

gem "parallel", "~> 1.26"

gem "sentry-ruby"
gem "sentry-rails"

gem "rmagick", "~> 6.1"

gem "jb", "~> 0.8.2"

gem "ferrum_pdf", "~> 3.2"

gem "literal", "~> 1.8"

gem "phlex-rails", "~> 2.3"

gem "xsv", "~> 1.3"

gem "phlex-pdf", "~> 0.1.2"

gem "paper_trail", "~> 17.0"
gem "sssecrets"

# fork = upstream PR #106 (maxp glyph mapping fix), unreleased as of 1.8.0; drop when ttfunk > 1.8.0 ships
gem "ttfunk", github: "24c02/ttfunk"

gem "hcbv4", "~> 0.2"

gem "pg_search", "~> 2.3"

gem "redcarpet", "~> 3.6"

gem "flipper", "~> 1.4"
gem "flipper-ui", "~> 1.4"
gem "flipper-active_record", "~> 1.4"

gem "toolchest", "~> 0.4"
