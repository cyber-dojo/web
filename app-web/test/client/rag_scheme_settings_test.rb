require_relative 'client_test_base'

# The settings dialog's traffic-lights entry chooses the kata's rag_scheme.
# Each choice is labelled with its own scheme's red, amber and green bulbs.
class RagSchemeSettingsTest < ClientTestBase

  test 'Rg5cC1', %w(
  | the settings dialog offers each rag_scheme, labelled with its own
  | red, amber and green bulbs, with the kata's rag_scheme selected
  ) do
    id = kata_with_one_test_run
    visit "/kata/edit/#{id}"
    wait_for_edit_page_ready
    open_settings_dialog
    assert_equal '2020', find('#settings-dialog input[name=rag_scheme]:checked').value
    %w[2020 2026].each do |scheme|
      bulbs = all("#settings-dialog label[for=rag-scheme-#{scheme}] img").map { |img| img[:src] }
      expected = %w[red amber green].map { |colour| "/images/traffic-light/#{scheme}/#{colour}.png" }
      assert_equal expected, bulbs.map { |src| URI(src).path }, scheme
    end
  end

  test 'Rg5cC2', %w(
  | choosing a rag_scheme in the settings dialog saves it to the kata
  | and switches the page's traffic-lights and favicon to it at once
  ) do
    id = kata_with_one_test_run
    visit "/kata/edit/#{id}"
    wait_for_edit_page_ready
    open_settings_dialog
    find('#rag-scheme-2026').click
    assert_equal '2026', saved_rag_scheme(id, '2026')
    assert_equal '2026', evaluate_script('document.documentElement.dataset.ragScheme')
    assert_equal '/images/favicon/2026.ico', evaluate_script(%q{document.querySelector('link[rel=icon]').getAttribute('href')})
    assert_equal [], traffic_light_srcs.grep_v(%r{\A/images/traffic-light/2026/})

    visit "/kata/edit/#{id}"
    wait_for_edit_page_ready
    assert_equal '2026', evaluate_script('document.documentElement.dataset.ragScheme')
  end

  test 'Rg5cC3', %w(
  | a rag_scheme the server refuses to save leaves the page, the settings
  | dialog and the kata on the kata's rag_scheme, and says it was not saved
  ) do
    id = kata_with_one_test_run
    visit "/kata/edit/#{id}"
    wait_for_edit_page_ready
    refuse_option_set_with(429)
    open_settings_dialog
    find('#rag-scheme-2026').click
    assert_equal 'rag_scheme not saved (429), please try again later', find('textarea#error', wait: 5).value
    assert_equal '2020', evaluate_script('document.documentElement.dataset.ragScheme')
    assert_equal '2020', find('#settings-dialog input[name=rag_scheme]:checked', visible: :all).value
    assert_equal [], traffic_light_srcs.grep_v(%r{\A/images/traffic-light/2020/})
    assert_equal '2020', saver.kata_option_get(id, 'rag_scheme')
  end

  test 'Rg5cD1', %w(
  | the dashboard a kata opens is in the rag_scheme the kata page is in,
  | including one chosen in the settings dialog since the page loaded
  ) do
    id = group_kata_with_one_test_run
    gid = saver.kata_manifest(id)['group_id']
    visit "/kata/edit/#{id}"
    wait_for_edit_page_ready
    open_settings_dialog
    find('#rag-scheme-2026').click
    assert_equal '2026', saved_rag_scheme(id, '2026')
    find('#settings-dialog .dialog-close').click
    execute_script('window.open = (url) => { window.openedUrl = url; };')
    find('#dashboard-button').click
    find('#dashboard-dialog .open-dashboard').click
    assert_equal "/dashboard/show/#{gid}?rag_scheme=2026", evaluate_script('window.openedUrl')
  end

  private

  # Makes the page's every /kata/option_set request get status, as nginx's
  # rate limit answers one, without the request reaching the server.
  def refuse_option_set_with(status)
    execute_script(<<~JS)
      const fetchToServer = window.fetch;
      window.fetch = (url, options) => (url === '/kata/option_set')
        ? Promise.resolve(new Response('', { status: #{status} }))
        : fetchToServer(url, options);
    JS
  end

  # Opens the edit page's settings dialog from the ... panel.
  def open_settings_dialog
    open_more_panel
    find('#settings-button').click
    assert_selector('#settings-dialog[open]', wait: 5)
  end

  # Returns the kata's saved rag_scheme once it is expected, or the last read after a wait.
  def saved_rag_scheme(id, expected)
    20.times do
      saved = saver.kata_option_get(id, 'rag_scheme')
      return saved if saved == expected
      sleep 0.3
    end
    saver.kata_option_get(id, 'rag_scheme')
  end

  # Returns the src of every traffic-light image in the live DOM, except the
  # settings dialog's samples of each rag_scheme.
  def traffic_light_srcs
    evaluate_script(<<~JS)
      Array.from(document.querySelectorAll('img:not(.rag-scheme-sample)'))
           .map(img => img.getAttribute('src'))
           .filter(src => src.includes('/images/traffic-light/'))
    JS
  end
end
