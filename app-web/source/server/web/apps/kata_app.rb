require_relative 'app_base'
require_relative '../files_from'
require_relative '../kata'

module Web
  # The kata edit page and everything it does: running tests, the inter-test
  # file events, reverting, checking out another avatar's light, the diffs.
  class KataApp < AppBase
    # Where this app mounts itself. Named here so config.ru and the tests
    # mount it identically. Rack strips it, so the routes below are the rest
    # of the path: /kata/edit/:id arrives here as /edit/:id.
    MOUNT_PATH = '/kata'.freeze

    include FilesFrom

    get '/edit/:id' do
      @runtime_env = ENV
      @id = @title = params[:id]
      @manifest = saver.kata_manifest(@id)
      @rag_scheme = @manifest.fetch('rag_scheme')
      @events = saver.kata_events(@id)
      last = saver.kata_event(@id, -1)
      @files = last['files']
      @stdout = last['stdout'] || { 'content' => '', 'truncated' => false }
      @stderr = last['stderr'] || { 'content' => '', 'truncated' => false }
      @status = last['status'] || ''
      erb :'kata/edit'
    end

    # - - - - - - - - - - - - - - - -
    # Inter-test file events

    post '/file_create' do
      spooler.kata_file_create(id, params_files, params[:filename],
                               laptop_id, tab_seq)
      status 204
      ''
    end

    post '/file_delete' do
      spooler.kata_file_delete(id, params_files, params[:filename],
                               laptop_id, tab_seq)
      status 204
      ''
    end

    post '/file_rename' do
      spooler.kata_file_rename(id, params_files, params[:old_filename],
                               params[:new_filename], laptop_id, tab_seq)
      status 204
      ''
    end

    post '/file_edit' do
      spooler.kata_file_edit(id, params_files, laptop_id, tab_seq)
      status 204
      ''
    end

    # - - - - - - - - - - - - - - - -
    # The core run-tests

    post '/run_tests/:id' do
      @id = params[:id]
      kata = Kata.new(externals, @id)
      t1 = time.now
      result, @files, @created, @changed = kata.run_tests(params)
      t2 = time.now
      @duration = Time.mktime(*t2) - Time.mktime(*t1)
      @stdout = result['stdout']
      @stderr = result['stderr']
      @status = result['status']
      @log    = result['log']
      @outcome = result['outcome']

      if @files.key?('outcome.special')
        @outcome = "#{@outcome}_special"
        @created.delete('outcome.special')
        @changed.delete('outcome.special')
        @files.delete('outcome.special')
      end

      # The write waits until the light has reached the browser. A healthy
      # spooler acks in about a millisecond against a runner call of several
      # hundred, so this is not about the ordinary case but the bad one. An
      # unreachable or hung spooler costs Net::HTTP's default 60-second connect
      # and read timeouts, and holding the light behind that would make the
      # browser wait a minute for a result the runner has already produced.
      summary = {
        duration: @duration,
        colour: @outcome,
        predicted: params['predicted'],
        revert_if_wrong: params['revert_if_wrong']
      }
      after_response do
        ran_tests(@id, @files, @stdout, @stderr, @status, summary)
      rescue SpoolerService::Error => e
        # The spooler write failed (it is down or unreachable), but the runner
        # already produced this traffic-light so we still show it. The browser
        # owns the displayed number and resolves a light's committed index
        # lazily from its major_index, so this uncommitted "ghost" carries no
        # index.
        stdout_stream.puts(e.message)
        stdout_stream.flush
      end

      @light = {
        'colour' => @outcome,
        'duration' => @duration,
        'predicted' => params['predicted'],
        'revert_if_wrong' => params['revert_if_wrong']
      }

      content_type :json
      {
        light: @light,
        outcome: @outcome,
        stdout: @stdout['content'],
        stderr: @stderr['content'],
        status: @status.to_s,
        log: @log.to_s,
        created: @created,
        changed: @changed
      }.to_json
    rescue RunnerService::Error => e
      # The runner refused the run (for example an untagged image_name). Its
      # message goes back as the body so the [test] error dialog can show it.
      status 500
      e.message
    end

    # - - - - - - - - - - - - - - - -
    # Auto-revert (edit page) back to the previous traffic-light after a
    # predicted-wrong [test]. Reverting to a past light chosen on the review
    # page goes through /kata/checkout instead.

    post '/auto_revert' do
      content_type :json
      events = saver.kata_events(id)
      # The auto-revert always reverts from the head (the just-tested light), so
      # seed the scan at the event before the head - read from the committed
      # events, not the client index - then walk back to the previous light.
      previous_index = events.size - 2
      previous_index -= 1 until light?(events[previous_index])
      args = [id, previous_index]
      json = source_event(id, previous_index, :revert, args)
      # The browser owns the displayed number and resolves the reverted light's
      # committed index lazily from its major_index, so the response carries no
      # position - just the source_event's files/outcome and revert metadata.
      spooler.kata_reverted(id, @files, @stdout, @stderr, @status, {
        colour: @colour,
        revert: args
      }, laptop_id, tab_seq)
      json.to_json
    end

    # - - - - - - - - - - - - - - - -
    # Checkout traffic-light from other avatar in group

    post '/checkout' do
      content_type :json
      src_avatar_index = params[:src_avatar_index]
      from = {
        id: params[:src_id],
        index: params[:src_index].to_i,
        major_index: params[:src_major_index].to_i,
        minor_index: params[:src_minor_index].to_i,
        avatarIndex: src_avatar_index == '' ? '' : src_avatar_index.to_i
      }
      json = source_event(from[:id], from[:index], :checkout, from)
      summary = { colour: @colour, checkout: from }
      # The browser owns the displayed number and resolves the checkout light's
      # committed index lazily from its major_index, so the response carries no
      # position - just the source_event's files/outcome and checkout metadata.
      spooler.kata_checked_out(id, @files, @stdout, @stderr, @status, summary,
                               laptop_id, tab_seq)
      json.to_json
    end

    # - - - - - - - - - - - - - - - -
    # Set light/dark or colour-syntax option

    post '/option_set' do
      content_type :json
      saver.kata_option_set(id, params[:name], params[:value])
      {}.to_json
    end

    # - - - - - - - - - - - - - - - -
    # Forking a kata, at the path the fork button used before it moved to the
    # /fork prefix. A review page loaded before that change holds JavaScript
    # posting here, and such a tab can stay open for hours. ForkApp is where
    # forking lives; this repeats its one-line body and can go once no browser
    # is still holding the old page. Its /group/fork twin lives in the app
    # mounted at /, since /group claims no mount of its own.

    post '/fork' do
      content_type :json
      { 'kata_fork' => saver.kata_fork(id, index) }.to_json
    end

    # - - - - - - - - - - - - - - - -
    # Diff

    get '/diff_summary' do
      content_type :json
      was = params[:was_index].to_i
      now = params[:now_index].to_i
      { diff_summary: saver.diff_summary(params[:id], was, now) }.to_json
    end

    get '/diff_lines' do
      content_type :json
      was = params[:was_index].to_i
      now = params[:now_index].to_i
      { diff_lines: saver.diff_lines(params[:id], was, now) }.to_json
    end

    # - - - - - - - - - - - - - - - -
    # The next event index the browser should hold. Lets a browser that lost
    # the response to an inter-test file event (eg its fetch aborted while the
    # saver still committed the event) resync its index to the committed head,
    # instead of sending a stale index the saver would reject as an out-of-order
    # event and the browser would show as a false mobbing dialog.

    get '/next_index/:id' do
      content_type :json
      events = saver.kata_events(params[:id])
      { next_index: events.last['index'] + 1 }.to_json
    end

    # - - - - - - - - - - - - - - - -

    private

    def params_files
      data = Rack::Utils.parse_nested_query(params[:data])
      files_from(data['file_content'])
    end

    def ran_tests(id, files, stdout, stderr, status, summary)
      if summary[:predicted] == 'none'
        spooler.kata_ran_tests(id, files, stdout, stderr, status, summary,
                               laptop_id, tab_seq)
      elsif summary[:predicted] == summary[:colour]
        spooler.kata_predicted_right(id, files, stdout, stderr, status,
                                     summary, laptop_id, tab_seq)
      else
        spooler.kata_predicted_wrong(id, files, stdout, stderr, status,
                                     summary, laptop_id, tab_seq)
      end
    end

    def source_event(src_id, src_index, name, value)
      event = saver.kata_event(src_id, src_index)
      @files  = event['files']
      @stdout = event['stdout']
      @stderr = event['stderr']
      @status = event['status']
      @colour = src_index == 0 ? 'create' : event['colour']
      {
        files: @files.to_h { |filename, file| [filename, file['content']] },
        stdout: @stdout,
        stderr: @stderr,
        status: @status,
        light: { colour: @colour, name => value }
      }
    end

    # A light is any event that is NOT a file event - the same exclusion-list
    # predicate saver uses (poly_filler.rb is_light?), so the two cannot
    # silently drift if a new light colour is added. The create event (colour
    # nil) and every traffic-light colour are lights; only the four file events
    # are not.
    FILE_EVENTS = %w[file_create file_delete file_rename file_edit]

    def light?(event)
      !FILE_EVENTS.include?(event['colour'])
    end
  end
end
