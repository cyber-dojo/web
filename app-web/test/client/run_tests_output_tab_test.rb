require_relative 'client_test_base'

# Which tab a [test] leaves selected: the output tab, except when the run
# timed out and printed nothing, when the file being edited stays in view
# behind the timed-out dialog rather than a blank output pane.
class RunTestsOutputTabTest < ClientTestBase

  test 'uT5a01', %w(
  | a [test] that times out with blank stdout and stderr leaves the file
  | being edited selected, not the output tab
  ) do
    open_edit_page_on('hiker.sh', max_seconds: 2)
    set_file_content('cyber-dojo.sh', 'while :; do :; done')
    run_tests_and_wait
    assert_selector('dialog#run-tests-info[open] .dialog-title', exact_text: 'timed out')
    assert_selector('#kata-page .tab.filename.selected', exact_text: 'hiker.sh')
    refute_selector('#kata-page .tab.output.selected')
  end

  test 'uT5a02', %w(
  | a [test] that prints output selects the output tab
  ) do
    open_edit_page_on('hiker.sh', max_seconds: 10)
    set_file_content('cyber-dojo.sh', 'echo some-output')
    run_tests_and_wait
    assert_selector('#kata-page .tab.output.selected')
  end

  test 'uT5a03', %w(
  | a [test] that prints nothing but does not time out
  | still selects the output tab
  ) do
    open_edit_page_on('hiker.sh', max_seconds: 10)
    set_file_content('cyber-dojo.sh', '')
    run_tests_and_wait
    refute_selector('dialog#run-tests-info[open]')
    assert_selector('#kata-page .tab.output.selected')
  end

  private

  # Opens the edit page of a fresh Bash/bats kata whose runs time out after
  # max_seconds, with filename selected.
  def open_edit_page_on(filename, max_seconds:)
    manifest = starter_manifest
    manifest['max_seconds'] = max_seconds
    id = saver.kata_create(manifest)
    visit "/kata/edit/#{id}"
    wait_for_edit_page_ready
    find('.filename', exact_text: filename).click
    assert_selector('#kata-page .tab.filename.selected', exact_text: filename)
  end

  # Replaces filename's content in its CodeMirror editor, which is what
  # runTests saves into the form before posting it.
  def set_file_content(filename, content)
    execute_script(
      "document.getElementById('syntax_highlight_file_content_for_#{filename}')" \
      ".CodeMirror.setValue(#{content.to_json})"
    )
  end

  # Drives the production run-tests path (the [test] button cannot be
  # scrolled into view in headless Firefox) and returns once its response
  # has been handled, which is when runTests calls its onComplete.
  def run_tests_and_wait
    execute_script('window.ranTests = false; cd.kata.runTests(() => { window.ranTests = true; })')
    100.times do
      return if evaluate_script('window.ranTests')
      sleep 0.3
    end
    flunk 'runTests never completed'
  end

end
