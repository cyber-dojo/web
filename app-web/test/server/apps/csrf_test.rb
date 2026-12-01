require_relative 'apps_test_base'

class CsrfTest < AppsTestBase

  test 'C5R8T2a',
  'POST with no csrf token returns 403' do
    in_kata do
      get '/alive'
      method(:post).super_method.call('/fork/kata', { id: @id, index: 0 })
      assert_equal 403, last_response.status
    end
  end

  test 'C5R8T2b',
  'POST with tampered csrf token returns 403' do
    in_kata do
      get '/alive'
      method(:post).super_method.call('/fork/kata', {
        id: @id, index: 0, authenticity_token: 'tampered'
      })
      assert_equal 403, last_response.status
    end
  end

  test 'C5R8T2c',
  'POST with the csrf token in the X-CSRF-Token header, as ajax sends it, is accepted' do
    in_kata do
      get '/alive'
      token = rack_mock_session.cookie_jar['csrf_token']
      method(:post).super_method.call('/fork/kata', { id: @id, index: 0 },
                                      { 'HTTP_X_CSRF_TOKEN' => token })
      assert_equal 200, last_response.status
    end
  end

end
