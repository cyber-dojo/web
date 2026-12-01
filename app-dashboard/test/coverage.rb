require 'simplecov'
require 'path_coverage'
require_relative 'simplecov_formatter_json'

APP_DIR = ENV.fetch('APP_DIR')

SimpleCov.start do
  coverage_dir(ENV.fetch('COVERAGE_ROOT'))
  enable_coverage(:branch)
  primary_coverage(:branch)
  filters.clear
  skip('test/id58_test_base.rb')
  root(APP_DIR)

  code_tab = ENV.fetch('COVERAGE_CODE_TAB_NAME')
  test_tab = ENV.fetch('COVERAGE_TEST_TAB_NAME')
  # group('debug') { |path| puts(path.filename); false }
  group(code_tab) { |path| path.filename.start_with?("#{APP_DIR}/source/") }
  group(test_tab) { |path| path.filename.start_with?("#{APP_DIR}/test/") }
end

# Prints each path through a decision or method that no test took. Its cover
# globs sweep every match off disk, loaded or not, so the test glob names only
# the tests of this run's type. The metric gate, which runs after the tests,
# is skipped.
TEST_GLOB = "test/#{ENV.fetch('TEST_TYPE')}/**/*.rb"

PathCoverage.start do
  root(APP_DIR)
  coverage_dir("#{ENV.fetch('COVERAGE_ROOT')}/paths")
  report(:gaps, :summary)
  max_paths(8)
  cover('source/dashboard/**/*.rb')
  cover(TEST_GLOB)
  skip('test/server/check_test_metrics.rb')
  group(ENV.fetch('COVERAGE_CODE_TAB_NAME'), 'source/dashboard/**/*.rb')
  group(ENV.fetch('COVERAGE_TEST_TAB_NAME'), TEST_GLOB)
end

formatters = [
  SimpleCov::Formatter::HTMLFormatter,
  CoverageMetricsFormatter
]
SimpleCov.formatters = SimpleCov::Formatter::MultiFormatter.new(formatters)
