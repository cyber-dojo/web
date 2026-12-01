require 'simplecov'
require 'path_coverage'
require_relative 'simplecov_json'
require_relative 'runs_text_reporter'
require_relative 'slim_json_reporter'

# The code is at ${APP_DIR}/source and the tests at the sibling ${APP_DIR}/test,
# so SimpleCov's root is ${APP_DIR} to cover both groups (see Dockerfile, ../saver).
APP_DIR = ENV['APP_DIR']

SimpleCov.start do
  enable_coverage(:branch)
  filters.clear
  coverage_dir(ENV['COVERAGE_ROOT'])
  root(APP_DIR)
  # group('debug') { |path| puts(path.filename); false }
  group('code') { |path| path.filename.start_with?("#{APP_DIR}/source/") }
  group('test') { |path| path.filename.start_with?("#{APP_DIR}/test/") }
end

# Prints each path through a decision or method that no test took. Its cover
# globs sweep every match off disk, loaded or not, so the test glob names only
# the tests of this run's type. The files required above, before it starts,
# and the metric gates, which run after the tests, are skipped. So is the test
# harness, id58_test_base.rb, which SimpleCov is told to ignore too.
TEST_GLOB = "test/#{ENV.fetch('TEST_TYPE')}/**/*.rb"

PathCoverage.start do
  root(APP_DIR)
  coverage_dir("#{ENV.fetch('COVERAGE_ROOT')}/paths")
  report(:gaps, :summary)
  max_paths(8)
  cover('source/creator/**/*.rb')
  cover('test/*.rb')
  cover(TEST_GLOB)
  skip('test/coverage.rb')
  skip('test/simplecov_json.rb')
  skip('test/runs_text_reporter.rb')
  skip('test/slim_json_reporter.rb')
  skip('test/log_metrics.rb')
  skip('test/id58_test_base.rb')
  skip('test/server/config/**/*.rb')
  group('code', 'source/creator/**/*.rb')
  group('test', 'test/*.rb', TEST_GLOB)
end

formatters = [SimpleCov::Formatter::HTMLFormatter,
              CoverageMetricsFormatter]
SimpleCov.formatters = SimpleCov::Formatter::MultiFormatter.new(formatters)

Minitest::Reporters.use!([
  RunsTextReporter.new,
  Minitest::Reporters::SlimJsonReporter.new,
  Minitest::Reporters::JUnitReporter.new("#{ENV.fetch('COVERAGE_ROOT')}/junit")
])
