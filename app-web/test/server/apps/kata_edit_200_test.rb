require_relative 'apps_test_base'

class KataEdit200Test  < AppsTestBase

  test 'BE79B9', %w(
  | edit landing page smoke test
  ) do
    in_kata do |kata|
      get "/kata/edit/#{kata.id}"
      assert last_response.ok?
    end
  end


  test 'BE79BC', %w(
  | edit landing page for a version 1 kata that has never run its tests.
  | Its last event is its creation event, which version 1 stores with no
  | stdout, stderr or status, so the page shows empty ones.
  ) do
    externals.instance_exec { @saver = NeverRanSaver.new(saver) }
    get '/kata/edit/H8NAvN'
    assert_equal 200, last_response.status
  end

  # The real saver, except that a kata's last event is its creation event, as
  # it is for a kata that has never run its tests.
  class NeverRanSaver < SimpleDelegator
    def kata_event(id, _index)
      __getobj__.kata_event(id, 0)
    end
  end

  test 'BE79BB', %w(
  | j() encodes special characters in the edit page initial load
  ) do
    in_kata do |kata|
      runner.stub_run(stdout: "BACK\\SLASH CRLF\r\nNEW\nLINE CR\rRETURN SINGLE'QUOTE DOUBLE\"QUOTE")
      post_run_tests
      get "/kata/edit/#{kata.id}"
      body = last_response.body
      assert_includes body, 'BACK\\\\SLASH'  # \    -> \\
      assert_includes body, 'CRLF\\nNEW'    # \r\n -> \n
      assert_includes body, 'NEW\\nLINE'    # \n   -> \n
      assert_includes body, 'CR\\nRETURN'   # \r   -> \n
      assert_includes body, "SINGLE\\'"     # '    -> \'
      assert_includes body, 'DOUBLE\\"'     # "    -> \"
    end
  end

end
