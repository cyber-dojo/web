require_relative 'client_test_base'

# Everything a kata page colours like a traffic-light takes its colour from
# the kata's rag_scheme. A count box beside a light, and a predict button,
# are filled with the light's master colour. Text coloured by a light is its
# master colour adjusted (lightness +7%, saturation -30%) to read as text.
class RagSchemeColoursTest < ClientTestBase

  test 'Rg5cB1', %w(
  | a kata page's predict buttons and its actual count box are filled with
  | the kata's rag_scheme master colours
  ) do
    masters.each do |scheme, colours|
      visit_kata_in scheme
      colours.each do |colour, rgb|
        assert_equal [rgb, rgb], background_and_border("button.predict.#{colour}"), "#{scheme} #{colour}"
        evaluate_script("$('.kata.traffic-lights-counts .#{colour}.count').addClass('actual').length")
        assert_equal rgb, background(".kata.traffic-lights-counts .#{colour}.count"), "#{scheme} #{colour}"
      end
    end
  end

  test 'Rg5cB2', %w(
  | text coloured red, amber or green on a kata page takes the kata's
  | rag_scheme master colour, adjusted to read as text
  ) do
    {
      '2020' => { 'red' => 'rgb(221, 75, 64)', 'amber' => 'rgb(210, 219, 75)', 'green' => 'rgb(107, 222, 69)' },
      '2026' => { 'red' => 'rgb(212, 116, 97)', 'amber' => 'rgb(221, 196, 63)', 'green' => 'rgb(96, 212, 176)' },
    }.each do |scheme, colours|
      visit_kata_in scheme
      colours.each do |colour, rgb|
        assert_equal rgb, text_colour(colour), "#{scheme} #{colour}"
      end
    end
  end

  private

  # Each rag_scheme's master red/amber/green, as baked into its lights.
  def masters
    {
      '2020' => { 'red' => 'rgb(250, 17, 0)', 'amber' => 'rgb(236, 251, 8)', 'green' => 'rgb(64, 255, 0)' },
      '2026' => { 'red' => 'rgb(240, 68, 34)', 'amber' => 'rgb(248, 208, 0)', 'green' => 'rgb(32, 240, 176)' },
    }
  end

  # Opens the edit page of a new kata whose rag_scheme is scheme.
  def visit_kata_in(scheme)
    id = kata_with_one_test_run
    saver.kata_option_set(id, 'rag_scheme', scheme)
    visit "/kata/edit/#{id}"
    wait_for_edit_page_ready
  end

  # Returns the computed background-color of the element at css.
  def background(css)
    evaluate_script("getComputedStyle(document.querySelector('#{css}')).backgroundColor")
  end

  # Returns the computed background-color and top border-color of the element at css.
  def background_and_border(css)
    evaluate_script(<<~JS)
      (() => {
        const style = getComputedStyle(document.querySelector('#{css}'));
        return [style.backgroundColor, style.borderTopColor];
      })()
    JS
  end

  # Returns the computed color of a span with class colour, added to the page.
  def text_colour(colour)
    evaluate_script(<<~JS)
      (() => {
        const span = document.createElement('span');
        span.className = '#{colour}';
        document.body.appendChild(span);
        return getComputedStyle(span).color;
      })()
    JS
  end
end
