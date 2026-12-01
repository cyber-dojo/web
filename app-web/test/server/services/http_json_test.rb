require_relative 'services_test_base'
require 'ostruct'

class HttpJsonTest < ServicesTestBase

  def hex_setup
    externals.runner_class = RunnerService
  end

  # - - - - - - - - - - - - - - - - - - - - - - - - - -

  class HttpJsonRequesterNotJsonHashStub
    def initialize(_hostname, _port)
    end
    def request(_req)
      OpenStruct.new(body:'[42]')
    end
  end

  test '12D2C7',
  'response.body is not JSON Hash raises' do
    set_http(HttpJsonRequesterNotJsonHashStub)
    stdout,stderr = capture_stdout_stderr do
      error = assert_raises(RunnerService::Error) { runner.ready? }
      assert_equal 'body is not JSON Hash', error.message, :error_message
    end
    assert_equal '', stderr, :stderr_is_empty
    refute_equal '', stdout, :stdout_is_not_empty
    expected = {
      'Exception: HttpJson::Responder' => {
        'path' => 'ready?',
        'args' => {},
        'body' => '[42]',
        'message' => 'body is not JSON Hash'
      }
    }
    assert_equal expected, JSON.parse!(stdout), :exception_info_printed_to_stdout
  end

  # - - - - - - - - - - - - - - - - - - - - - - - - - -

  class HttpJsonRequesterExceptionKeyStub
    def initialize(_hostname, _port)
    end
    def request(_req)
      OpenStruct.new(body:'{"exception":"http-stub-threw"}')
    end
  end

  test '12D2C9',
  'response.body has exception key raises' do
    set_http(HttpJsonRequesterExceptionKeyStub)
    stdout,stderr = capture_stdout_stderr do
      error = assert_raises(RunnerService::Error) { runner.ready? }
      assert_equal 'http-stub-threw', error.message, :error_message
    end
    assert_equal '', stderr, :stderr_is_empty
    refute_equal '', stdout, :stdout_is_not_empty
    expected = {
      'Exception: HttpJson::Responder' => {
        'path' => 'ready?',
        'args' => {},
        'body' => '{"exception":"http-stub-threw"}',
        'message' => 'http-stub-threw'
      }
    }
    assert_equal expected, JSON.parse!(stdout), :exception_info_printed_to_stdout    
  end

  # - - - - - - - - - - - - - - - - - - - - - - - - - -

  def runner_exception
    {
      'path' => '/ready',
      'body' => '{"id":"FxWwrr"}',
      'class' => 'Runner',
      'message' => 'unversioned image_name',
      'backtrace' => [
        '/runner/source/server/dispatcher.rb:28:in `rescue in call\'',
        '/runner/source/server/rack_dispatcher.rb:15:in `call\''
      ]
    }
  end

  class HttpJsonRequesterExceptionHashStub
    def initialize(_hostname, _port)
    end
    def request(_req)
      OpenStruct.new(body:JSON.generate({ 'exception' => HttpJsonTest.new(nil).runner_exception }))
    end
  end

  class HttpJsonRequesterExceptionHashNoBodyStub
    def initialize(_hostname, _port)
    end
    def request(_req)
      exception = HttpJsonTest.new(nil).runner_exception.except('body')
      OpenStruct.new(body:JSON.generate({ 'exception' => exception }))
    end
  end

  test '12D2CE',
  'response.body with exception Hash that has no body raises its whole pretty JSON' do
    set_http(HttpJsonRequesterExceptionHashNoBodyStub)
    expected = {
      'path' => '/ready',
      'class' => 'Runner',
      'message' => 'unversioned image_name',
      'backtrace' => runner_exception['backtrace']
    }
    _stdout, stderr = capture_stdout_stderr do
      error = assert_raises(RunnerService::Error) { runner.ready? }
      assert_equal JSON.pretty_generate(expected), error.message, :error_message
    end
    assert_equal '', stderr, :stderr_is_empty
  end

  # - - - - - - - - - - - - - - - - - - - - - - - - - -

  class HttpJsonRequesterExceptionHashOnlyBodyStub
    def initialize(_hostname, _port)
    end
    def request(_req)
      OpenStruct.new(body:JSON.generate({ 'exception' => { 'body' => '{"id":"FxWwrr"}' } }))
    end
  end

  test '12D2CF',
  'response.body with exception Hash that has only a body raises an empty pretty JSON' do
    set_http(HttpJsonRequesterExceptionHashOnlyBodyStub)
    _stdout, stderr = capture_stdout_stderr do
      error = assert_raises(RunnerService::Error) { runner.ready? }
      assert_equal '{}', error.message, :error_message
    end
    assert_equal '', stderr, :stderr_is_empty
  end

  # - - - - - - - - - - - - - - - - - - - - - - - - - -

  test '12D2CB',
  'response.body with exception Hash raises its pretty JSON without the body' do
    set_http(HttpJsonRequesterExceptionHashStub)
    stdout,stderr = capture_stdout_stderr do
      error = assert_raises(RunnerService::Error) { runner.ready? }
      expected = runner_exception.except('body')
      assert_equal JSON.pretty_generate(expected), error.message, :error_message
    end
    assert_equal '', stderr, :stderr_is_empty
    logged = JSON.parse!(stdout)['Exception: HttpJson::Responder']['message']
    assert_equal runner_exception, logged, :full_exception_printed_to_stdout
  end

  # - - - - - - - - - - - - - - - - - - - - - - - - - -

  class HttpJsonRequesterNoPathKeyStub
    def initialize(_hostname, _port)
    end
    def request(_req)
      OpenStruct.new(body:'{"different":true}')
    end
  end

  test '12D2C8',
  'JSON Hash with no key to match path raises' do
    set_http(HttpJsonRequesterNoPathKeyStub)
    stdout,stderr = capture_stdout_stderr do    
      error = assert_raises(RunnerService::Error) { runner.ready? }
      assert_equal 'body is missing :path key', error.message, :error_message
    end
    assert_equal '', stderr, :stderr_is_empty
    refute_equal '', stdout, :stdout_is_not_empty
    expected = {
      'Exception: HttpJson::Responder' => {
        'path' => 'ready?',
        'args' => {},
        'body' => '{"different":true}',
        'message' => 'body is missing :path key'
      }
    }
    assert_equal expected, JSON.parse!(stdout), :exception_info_printed_to_stdout        
  end

  # - - - - - - - - - - - - - - - - - - - - - - - - - -

  class HttpJsonRequesterHasPathKeyStub
    def initialize(_hostname, _port)
    end
    def request(_req)
      OpenStruct.new(body:'{"ready?":[493]}')
    end
  end

  test '12D2CA',
  'JSON Hash with key to match path returns the value for the key' do
    set_http(HttpJsonRequesterHasPathKeyStub)
    json = runner.ready?
    assert_equal([493], json)
  end

  # - - - - - - - - - - - - - - - - - - - - - - - - - -

  class HttpJsonRequesterRaisesStub
    def initialize(_hostname, _port)
    end
    def request(_req)
      raise 'http-request-raised'
    end
  end

  test '12D2CC',
  'a get whose http request raises raises the service error with its message' do
    set_http(HttpJsonRequesterRaisesStub)
    stdout,stderr = capture_stdout_stderr do
      error = assert_raises(RunnerService::Error) { runner.ready? }
      assert_equal 'http-request-raised', error.message, :error_message
    end
    assert_equal '', stderr, :stderr_is_empty
    assert_equal '', stdout, :stdout_is_empty
  end

  test '12D2CD',
  'a post whose http request raises raises the service error with its message' do
    set_http(HttpJsonRequesterRaisesStub)
    stdout,stderr = capture_stdout_stderr do
      error = assert_raises(SaverService::Error) { saver.group_join('5U2J18') }
      assert_equal 'http-request-raised', error.message, :error_message
    end
    assert_equal '', stderr, :stderr_is_empty
    assert_equal '', stdout, :stdout_is_empty
  end

end
