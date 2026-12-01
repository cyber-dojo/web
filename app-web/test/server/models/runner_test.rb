require_relative 'models_test_base'

class RunnerTest < ModelsTestBase

  #- - - - - - - - - - - - - - - - - - - - - - - - - - - - - - - - -

  test 'Nn2151',
  'green: expected=42, actual=6*7' do
    runner.stub_run(outcome:'green')
    in_new_kata do |kata|
      result = kata.run_tests(kata_params(kata))
      assert_equal 'green', result[0]['outcome'], :green
    end
  end

  #- - - - - - - - - - - - - - - - - - - - - - - - - - - - - - - - -

  test 'Nn2152',
  'timed_out: infinite loop' do
    runner.stub_run(outcome:'timed_out')
    in_new_kata do |kata|
      result = kata.run_tests(kata_params(kata))
      assert_equal 'timed_out', result[0]['outcome'], :timed_out
    end
  end

  test 'Nn2153', %w(
  | the runner is asked to run the kata's id suffixed with the params' index,
  | and with 0 when the params carry no index
  ) do
    recorder = IdRecordingRunner.new(externals)
    externals.instance_exec { @runner = recorder }
    in_new_kata do |kata|
      kata.run_tests(kata_params(kata).merge(index: '3'))
      kata.run_tests(kata_params(kata))
      assert_equal ["#{kata.id}-3", "#{kata.id}-0"], recorder.ids
    end
  end

  # A RunnerStub that also keeps the id of each run it is asked for.
  class IdRecordingRunner < RunnerStub
    def initialize(externals)
      super
      @ids = []
    end

    attr_reader :ids

    def run_cyber_dojo_sh(args)
      @ids << args[:id]
      super
    end
  end

  private

  def kata_params(kata)
    {
      id:kata.id,
      image_name:kata.manifest['image_name'],
      max_seconds:kata.manifest['max_seconds'],
      file_content:plain(kata.event(-1)['files'])
    }
  end

end
