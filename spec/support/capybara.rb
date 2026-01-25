# frozen_string_literal: true

require "capybara/rspec"
require "selenium-webdriver"

# Configure Capybara
Capybara.default_max_wait_time = 10
Capybara.server = :puma, { Silent: true }
Capybara.server_host = "0.0.0.0"
Capybara.server_port = 3001

# Check if using remote Selenium (Docker)
SELENIUM_URL = ENV.fetch("SELENIUM_URL", nil)
# Set HEADLESS=false to run with visible browser
HEADLESS = ENV.fetch("HEADLESS", "true") != "false"

if SELENIUM_URL
  # Remote Selenium (Docker) configuration
  Capybara.register_driver :selenium_chrome_headless do |app|
    options = Selenium::WebDriver::Chrome::Options.new
    options.add_argument("--headless=new")
    options.add_argument("--no-sandbox")
    options.add_argument("--disable-dev-shm-usage")
    options.add_argument("--disable-gpu")
    options.add_argument("--window-size=1920,1080")

    Capybara::Selenium::Driver.new(
      app,
      browser: :remote,
      url: SELENIUM_URL,
      options: options
    )
  end

  Capybara.register_driver :selenium_chrome do |app|
    options = Selenium::WebDriver::Chrome::Options.new
    options.add_argument("--no-sandbox")
    options.add_argument("--disable-dev-shm-usage")
    options.add_argument("--window-size=1920,1080")

    Capybara::Selenium::Driver.new(
      app,
      browser: :remote,
      url: SELENIUM_URL,
      options: options
    )
  end

  # For remote Selenium, app URL needs to be accessible from Docker container
  Capybara.app_host = "http://#{ENV.fetch('APP_HOST', 'host.docker.internal')}:3001"
else
  # Local Chrome configuration
  Capybara.register_driver :selenium_chrome_headless do |app|
    options = Selenium::WebDriver::Chrome::Options.new
    options.add_argument("--headless=new")
    options.add_argument("--no-sandbox")
    options.add_argument("--disable-dev-shm-usage")
    options.add_argument("--disable-gpu")
    options.add_argument("--window-size=1920,1080")

    Capybara::Selenium::Driver.new(
      app,
      browser: :chrome,
      options: options
    )
  end

  Capybara.register_driver :selenium_chrome do |app|
    options = Selenium::WebDriver::Chrome::Options.new
    options.add_argument("--window-size=1920,1080")

    Capybara::Selenium::Driver.new(
      app,
      browser: :chrome,
      options: options
    )
  end
end

# Use headless Chrome by default
Capybara.default_driver = :rack_test
Capybara.javascript_driver = :selenium_chrome_headless

# Configure RSpec for system tests
RSpec.configure do |config|
  config.before(:each, type: :system) do
    if HEADLESS
      driven_by :selenium_chrome_headless
    else
      driven_by :selenium_chrome
    end
  end

  config.before(:each, type: :system, js: true) do
    if HEADLESS
      driven_by :selenium_chrome_headless
    else
      driven_by :selenium_chrome
    end
  end

  # Use visible Chrome for debugging (tag with :visual)
  config.before(:each, type: :system, visual: true) do
    driven_by :selenium_chrome
  end
end
