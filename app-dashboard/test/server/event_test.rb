require_relative 'test_base'
require_source 'helpers/event'

class EventTest < TestBase

  test 'e7v3n1', %w(
  | an event whose summary has no colour has the empty colour,
  | so it is not a traffic-light
  ) do
    event = DashboardApp::Event.new({ 'index' => 3, 'time' => [2026, 7, 22, 9, 0, 30, 0] })
    assert_equal :'', event.colour
    assert_equal false, event.light?
  end
end
