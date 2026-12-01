require_relative 'lib_test_base'
require_source 'time_adapter'

class TimeAdapterTest < LibTestBase

  # - - - - - - - - - - - - - -

  test 'x819F0',
  'now returns 7 integers to make a Time from' do
    time = TimeAdapter.new
    now1 = time.now
    assert_equal [Integer] * 7, now1.map(&:class)
    now2 = Time.now
    duration = Time.mktime(*now2) - Time.mktime(*now1)
    assert duration.is_a?(Float)
  end

end
