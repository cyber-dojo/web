require_relative 'apps_test_base'

class DiffTest < AppsTestBase

  # - - - - - - - - - - - - - - - -

  test 'C8B4E1', %w(
  | diff_lines() shows changed and unchanged files
  | between two traffic-light events
  ) do
    in_kata do
      post_run_tests # 1==ran-tests
      was_index = 1
      @files['hiker.sh'] = @files['hiker.sh'].sub('6 * 9', '6 * 7')
      post_run_tests # 2==file-edit, 3==ran-tests
      now_index = kata.events.last['index']

      get '/kata/diff_lines', { id: @id, was_index: was_index, now_index: now_index }
      assert last_response.ok?

      by_type = json['diff_lines'].group_by { |d| d['type'] }
      assert_equal({ 'changed' => 1, 'unchanged' => 4 }, by_type.transform_values(&:size))
      changed = by_type['changed']
      assert_equal 'hiker.sh', changed[0]['new_filename']
      assert_equal({ 'added' => 1, 'deleted' => 1, 'same' => 5 }, changed[0]['line_counts'])
      refute_nil changed[0]['lines']
    end
  end

  # - - - - - - - - - - - - - - - -

  test 'C8B4E2', %w(
  | diff_summary() shows changed and unchanged files
  | between two traffic-light events
  | but does not include line-level diff data
  ) do
    in_kata do
      post_run_tests # 1==ran-tests
      was_index = 1
      @files['hiker.sh'] = @files['hiker.sh'].sub('6 * 9', '6 * 7')
      post_run_tests # 2==file-edit, 3==ran-tests
      now_index = kata.events.last['index']

      get '/kata/diff_summary', { id: @id, was_index: was_index, now_index: now_index }
      assert last_response.ok?

      by_type = json['diff_summary'].group_by { |d| d['type'] }
      assert_equal({ 'changed' => 1, 'unchanged' => 4 }, by_type.transform_values(&:size))
      changed = by_type['changed']
      assert_equal 'hiker.sh', changed[0]['new_filename']
      assert_equal({ 'added' => 1, 'deleted' => 1, 'same' => 5 }, changed[0]['line_counts'])
      assert_nil changed[0]['lines']
    end
  end

end
