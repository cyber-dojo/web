require_relative '../id58_test_base'
require 'capybara/minitest'

# Base for the browser (Capybara + Selenium) tests. These run inside the
# dashboard container and drive Firefox in the selenium container, which loads
# the dashboard through the real nginx (http://nginx) over the compose network,
# as production does. Unlike the in-process Rack tests in test/server, these
# render the page and run its JavaScript.
class BrowserTestBase < Id58TestBase

  include Capybara::DSL
  include Capybara::Minitest::Assertions

  Capybara.register_driver :selenium do |app|
    Capybara::Selenium::Driver.new(app,
                                   browser: :remote,
                                   url: 'http://selenium:4444/wd/hub',
                                   capabilities: :firefox)
  end

  # Points Capybara at nginx through the remote Firefox.
  def setup
    super
    Capybara.app_host       = 'http://nginx'
    Capybara.current_driver = :selenium
    Capybara.run_server     = false
  end

  # Ends the browser session, so no cookie or page carries into the next test.
  def teardown
    Capybara.reset_sessions!
    Capybara.app_host = nil
    super
  end

end
