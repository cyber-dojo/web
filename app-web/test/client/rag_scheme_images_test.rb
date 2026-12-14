require_relative 'client_test_base'

# Every traffic-light image a page shows, whether its erb rendered it or its
# JavaScript built it, is in the page's rag_scheme directory. The one
# exception is the settings dialog's sample bulbs of each rag_scheme.
class RagSchemeImagesTest < ClientTestBase

  test 'Rg5cA1', %w(
  | every traffic-light image on a kata's edit page is in the kata's
  | rag_scheme directory
  ) do
    id = kata_with_one_test_run
    saver.kata_option_set(id, 'rag_scheme', '2026')
    visit "/kata/edit/#{id}"
    wait_for_edit_page_ready
    assert_traffic_lights_in '2026'
  end

  test 'Rg5cA2', %w(
  | every traffic-light image on a review page is in the browser's
  | rag_scheme directory
  ) do
    id = kata_with_one_test_run
    visit "/review/show/#{id}?rag_scheme=2026"
    assert_selector('#review-page .tab.filename.selected', wait: 5)
    assert_traffic_lights_in '2026'
  end

  private

  # Asserts the live DOM has traffic-light images and each is in the scheme
  # directory, except the settings dialog's samples of each rag_scheme.
  def assert_traffic_lights_in(scheme)
    srcs = evaluate_script(<<~JS)
      Array.from(document.querySelectorAll('img:not(.rag-scheme-sample)'))
           .map(img => img.getAttribute('src'))
           .filter(src => src.includes('/images/traffic-light/'))
    JS
    refute_empty srcs
    assert_equal [], srcs.grep_v(%r{\A/images/traffic-light/#{scheme}/})
  end
end
