require "spec_helper"
ENV["RAILS_ENV"] = "test"
require_relative "../config/environment"
abort("The Rails environment is running in production mode!") if Rails.env.production?

require "rspec/rails"
require "shoulda/matchers"
require "webmock/rspec"
require "prop_check"
require "factory_trace" # reports unused factories when FB_TRACE is set: see bin/checks

# No example may reach the network: the API example has no outgoing requests.
WebMock.disable_net_connect!

Shoulda::Matchers.configure do |config|
  config.integrate do |with|
    with.test_framework :rspec
    with.library :rails
  end
end

ActiveRecord::Migration.maintain_test_schema!

RSpec.configure do |config|
  config.use_transactional_fixtures = true
  config.infer_spec_type_from_file_location!
  config.filter_rails_from_backtrace!
  config.include FactoryBot::Syntax::Methods

  # Any N+1 query fails the example (Bullet raises; Prosopite is checked here).
  config.around do |example|
    Prosopite.scan
    example.run
  ensure
    Prosopite.finish
  end
end
