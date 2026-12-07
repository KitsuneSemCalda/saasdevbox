# SimpleCov and Undercover must start before the application loads.
require "simplecov"
require "undercover/simplecov_formatter"

SimpleCov.formatter = SimpleCov::Formatter::MultiFormatter.new(
  [ SimpleCov::Formatter::HTMLFormatter, SimpleCov::Formatter::Undercover ]
)
SimpleCov.start "rails" do
  enable_coverage :branch
  # 100 by default. MIN_COVERAGE=0 lets you run a single file without failing.
  minimum = Integer(ENV.fetch("MIN_COVERAGE", "100"))
  minimum_coverage line: minimum, branch: minimum
  # In CI, a run may not cover less than the last one. A run that is allowed to cover
  # less (MIN_COVERAGE=0: one file, or the specs that regenerate openapi/v1.yml) is not
  # compared, or the second run of bin/checks would always "drop".
  refuse_coverage_drop :line, :branch if ENV["CI"] && minimum.positive?
end

RSpec.configure do |config|
  config.expect_with(:rspec) { |expectations| expectations.include_chain_clauses_in_custom_matcher_descriptions = true }
  config.mock_with(:rspec) { |mocks| mocks.verify_partial_doubles = true }
  config.shared_context_metadata_behavior = :apply_to_host_groups
  config.disable_monkey_patching!
  config.example_status_persistence_file_path = "tmp/rspec_status.txt"
  config.profile_examples = 3
end
