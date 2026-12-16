FerrumPdf.configure do |config|
  config.process_timeout = 30
  config.browser_options = { "no-sandbox" => nil }
  config.browser_path = "/usr/bin/chromium" if Rails.env.production?
end
