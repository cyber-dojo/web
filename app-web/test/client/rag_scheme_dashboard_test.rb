require_relative 'client_test_base'

# A dashboard, served by the dashboard app through the same nginx, shows
# every traffic-light image in its rag_scheme, including those its
# JavaScript builds on each refresh.
class RagSchemeDashboardTest < ClientTestBase

  test 'Rg5dA1', %w(
  | every traffic-light image a dashboard's JavaScript builds is in the
  | dashboard's rag_scheme directory
  ) do
    id = group_kata_with_one_test_run
    gid = saver.kata_manifest(id)['group_id']
    %w[2020 2026].each do |scheme|
      visit "/dashboard/show/#{gid}?rag_scheme=#{scheme}"
      assert_selector('img.diff-traffic-light', wait: 10)
      srcs = traffic_light_srcs
      refute_empty srcs, scheme
      assert_equal [], srcs.grep_v(%r{\A/images/traffic-light/#{scheme}/}), scheme
    end
  end

  test 'Rg5dA2', %w(
  | a dashboard's pie charts are in the red, amber and green of its rag_scheme
  ) do
    id = group_kata_with_one_test_run
    gid = saver.kata_manifest(id)['group_id']
    masters = {
      '2020' => %w[#FA1100 #ECFB08 #40FF00],
      '2026' => %w[#F04422 #F8D000 #20F0B0]
    }
    masters.each do |scheme, expected|
      visit "/dashboard/show/#{gid}?rag_scheme=#{scheme}"
      assert_selector('canvas.pie', wait: 10)
      colours = evaluate_script(<<~JS)
        Chart.getChart(document.querySelector('canvas.pie'))
             .data.datasets[0].backgroundColor.slice(0, 3)
      JS
      assert_equal expected, colours, scheme
    end
  end

  test 'Rg5dB1', %w(
  | a dashboard's rag_scheme dropdown shows its rag_scheme's red, amber
  | and green bulbs, and opens a row of bulbs per rag_scheme, its own marked
  ) do
    id = group_kata_with_one_test_run
    gid = saver.kata_manifest(id)['group_id']
    visit "/dashboard/show/#{gid}?rag_scheme=2026"
    assert_equal bulbs('2026'), sample_srcs('#rag-scheme-button')
    refute_selector('#rag-scheme-list', visible: true)
    find('#rag-scheme-button').click
    assert_selector('#rag-scheme-list', visible: true)
    %w[2020 2026].each do |scheme|
      assert_equal bulbs(scheme), sample_srcs(%(.rag-scheme-row[data-rag-scheme="#{scheme}"])), scheme
    end
    assert_equal ['2026'], all('.rag-scheme-row.selected').map { |row| row['data-rag-scheme'] }
  end

  test 'Rg5dB4', %w(
  | every panel in a dashboard's controls row, the rag_scheme panel
  | included, is 30px tall with the same top, and the rag_scheme panel's
  | bulbs are round, like the dashboard's traffic-lights
  ) do
    id = group_kata_with_one_test_run
    gid = saver.kata_manifest(id)['group_id']
    visit "/dashboard/show/#{gid}"
    assert_selector('img.diff-traffic-light', wait: 10)
    boxes = evaluate_script(<<~JS)
      Object.fromEntries(Array.from(document.querySelectorAll('#controls > [id$=-panel]'))
        .map(panel => [panel.id, [panel.getBoundingClientRect().top, panel.getBoundingClientRect().height]]))
    JS
    assert_equal %w[age-panel auto-refresh-panel detailed-panel minute-columns-panel rag-scheme-panel], boxes.keys.sort
    assert_equal [30], boxes.values.map(&:last).uniq, boxes
    assert_equal 1, boxes.values.map(&:first).uniq.size, boxes
    bulb = evaluate_script(<<~JS)
      (() => {
        const img = document.querySelector('#rag-scheme-button img.rag-scheme-sample');
        const style = getComputedStyle(img);
        return [img.getBoundingClientRect().width, style.borderTopLeftRadius];
      })()
    JS
    assert_equal [18, '50%'], bulb
  end

  test 'Rg5dB5', %w(
  | the bulbs in a dashboard's rag_scheme panel sit centred in it,
  | with as much room below them as above
  ) do
    id = group_kata_with_one_test_run
    gid = saver.kata_manifest(id)['group_id']
    visit "/dashboard/show/#{gid}"
    assert_selector('#rag-scheme-button img.rag-scheme-sample')
    gaps = evaluate_script(<<~JS)
      (() => {
        const panel = document.querySelector('#rag-scheme-panel').getBoundingClientRect();
        const bulb = document.querySelector('#rag-scheme-button img.rag-scheme-sample').getBoundingClientRect();
        return [bulb.top - panel.top, panel.bottom - bulb.bottom];
      })()
    JS
    assert_equal gaps.first, gaps.last, gaps
  end

  test 'Rg5dB2', %w(
  | choosing a row in a dashboard's rag_scheme dropdown switches the
  | dashboard to that rag_scheme, closes the list, and keeps it in the
  | rag_scheme cookie for a reload with no rag_scheme param
  ) do
    id = group_kata_with_one_test_run
    gid = saver.kata_manifest(id)['group_id']
    visit "/dashboard/show/#{gid}"
    assert_selector('img.diff-traffic-light', wait: 10)
    find('#rag-scheme-button').click
    find('.rag-scheme-row[data-rag-scheme="2026"]').click
    refute_selector('#rag-scheme-list', visible: true)
    assert_equal '2026', evaluate_script('document.documentElement.dataset.ragScheme')
    assert_equal bulbs('2026'), sample_srcs('#rag-scheme-button')
    assert_equal [], traffic_light_srcs.grep_v(%r{\A/images/traffic-light/2026/})
    assert_equal 'rag_scheme=2026', evaluate_script('document.cookie')

    visit "/dashboard/show/#{gid}"
    assert_selector('img.diff-traffic-light', wait: 10)
    assert_equal '2026', evaluate_script('document.documentElement.dataset.ragScheme')
    assert_equal [], traffic_light_srcs.grep_v(%r{\A/images/traffic-light/2026/})
  end

  test 'Rg5dB3', %w(
  | choosing a row in a dashboard's rag_scheme dropdown sets the rag_scheme
  | param in the page's URL, so a reload opens in the chosen rag_scheme
  ) do
    id = group_kata_with_one_test_run
    gid = saver.kata_manifest(id)['group_id']
    visit "/dashboard/show/#{gid}?rag_scheme=2020"
    assert_selector('img.diff-traffic-light', wait: 10)
    find('#rag-scheme-button').click
    find('.rag-scheme-row[data-rag-scheme="2026"]').click
    assert_equal '2026', URI.decode_www_form(URI(current_url).query).to_h['rag_scheme']

    refresh
    assert_selector('img.diff-traffic-light', wait: 10)
    assert_equal '2026', evaluate_script('document.documentElement.dataset.ragScheme')
  end

  test 'Rg5dC1', %w(
  | the review a dashboard's traffic-light opens is in the rag_scheme
  | the dashboard is in, including one chosen since the page loaded
  ) do
    id = group_kata_with_one_test_run
    gid = saver.kata_manifest(id)['group_id']
    visit "/dashboard/show/#{gid}"
    assert_selector('img.diff-traffic-light', wait: 10)
    find('#rag-scheme-button').click
    find('.rag-scheme-row[data-rag-scheme="2026"]').click
    assert_selector('img.diff-traffic-light', wait: 10)
    execute_script('window.open = (url) => { window.openedUrl = url; };')
    find('img.diff-traffic-light').click
    opened = URI(evaluate_script('window.openedUrl'))
    assert_equal "/review/show/#{id}", opened.path
    assert_equal '2026', URI.decode_www_form(opened.query).to_h['rag_scheme']
  end

  private

  # Returns the srcs of scheme's red, amber and green bulb images.
  def bulbs(scheme)
    %w[red amber green].map { |colour| "/images/traffic-light/#{scheme}/#{colour}.png" }
  end

  # Returns the src of each rag_scheme sample bulb inside the element at css.
  def sample_srcs(css)
    find(css, visible: :all).all('img.rag-scheme-sample', visible: :all).map { |img| URI(img[:src]).path }
  end

  # Returns the src of every traffic-light image in the live DOM, except
  # samples of each rag_scheme offered for choosing one.
  def traffic_light_srcs
    evaluate_script(<<~JS)
      Array.from(document.querySelectorAll('img:not(.rag-scheme-sample)'))
           .map(img => img.getAttribute('src'))
           .filter(src => src.includes('/images/traffic-light/'))
    JS
  end
end
