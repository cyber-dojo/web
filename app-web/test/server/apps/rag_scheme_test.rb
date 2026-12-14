require_relative 'apps_test_base'

class RagSchemeTest < AppsTestBase

  # A kata page takes its rag_scheme from the kata's saved option.
  # A review page takes it from the rag_scheme param, else the
  # rag_scheme cookie, else the default 2020. An unknown one gets the default.

  test 'F3A9C0', %w(
  | a new kata's edit page renders the default 2020 rag_scheme
  | on its html element and as its favicon
  ) do
    in_kata do |kata|
      get "/kata/edit/#{kata.id}"
      assert last_response.ok?
      assert_rag_scheme '2020'
    end
  end

  test 'F3A9C1', %w(
  | a kata's edit page renders the kata's saved rag_scheme
  | on its html element and as its favicon
  ) do
    in_kata do |kata|
      post '/kata/option_set', { id: kata.id, name: 'rag_scheme', value: '2026' }
      assert last_response.ok?
      get "/kata/edit/#{kata.id}"
      assert last_response.ok?
      assert_rag_scheme '2026'
    end
  end

  test 'F3A9C2', %w(
  | a review page with no rag_scheme param and no rag_scheme cookie
  | renders the default 2020 rag_scheme
  ) do
    in_kata do |kata|
      get "/review/show/#{kata.id}", { was_index: -1, now_index: -1 }
      assert last_response.ok?
      assert_rag_scheme '2020'
    end
  end

  test 'F3A9C3', %w(
  | a review page with no rag_scheme param renders the rag_scheme cookie
  ) do
    in_kata do |kata|
      set_cookie 'rag_scheme=2026'
      get "/review/show/#{kata.id}", { was_index: -1, now_index: -1 }
      assert last_response.ok?
      assert_rag_scheme '2026'
    end
  end

  test 'F3A9C4', %w(
  | a review page renders the rag_scheme param in preference to the rag_scheme cookie
  ) do
    in_kata do |kata|
      set_cookie 'rag_scheme=2026'
      get "/review/show/#{kata.id}", { was_index: -1, now_index: -1, rag_scheme: '2020' }
      assert last_response.ok?
      assert_rag_scheme '2020'
    end
  end

  test 'F3A9C5', %w(
  | a review page with an unknown rag_scheme param renders the default 2020 rag_scheme
  ) do
    in_kata do |kata|
      get "/review/show/#{kata.id}", { was_index: -1, now_index: -1, rag_scheme: '2019' }
      assert last_response.ok?
      assert_rag_scheme '2020'
    end
  end

  test 'F3A9C6', %w(
  | a review page with an unknown rag_scheme cookie renders the default 2020 rag_scheme
  ) do
    in_kata do |kata|
      set_cookie 'rag_scheme=2019'
      get "/review/show/#{kata.id}", { was_index: -1, now_index: -1 }
      assert last_response.ok?
      assert_rag_scheme '2020'
    end
  end

  test 'F3A9C7', %w(
  | every traffic-light image on a kata's edit page is in the kata's rag_scheme directory
  ) do
    %w[2020 2026].each do |scheme|
      in_kata do |kata|
        post '/kata/option_set', { id: kata.id, name: 'rag_scheme', value: scheme }
        get "/kata/edit/#{kata.id}"
        assert last_response.ok?
        assert_traffic_lights_in scheme
      end
    end
  end

  test 'F3A9C8', %w(
  | every traffic-light image on a review page is in the browser's rag_scheme directory
  ) do
    %w[2020 2026].each do |scheme|
      in_kata do |kata|
        get "/review/show/#{kata.id}", { was_index: -1, now_index: -1, rag_scheme: scheme }
        assert last_response.ok?
        assert_traffic_lights_in scheme
      end
    end
  end

  private

  # Asserts the page has traffic-light images and each is in the scheme
  # directory, except the settings dialog's samples of each rag_scheme.
  def assert_traffic_lights_in(scheme)
    body = last_response.body.gsub(/<img class="rag-scheme-sample"[^>]*>/, '')
    paths = body.scan(%r{/images/traffic-light/[^"'`\s]*})
    refute_empty paths
    assert_equal [], paths.grep_v(%r{\A/images/traffic-light/#{scheme}/})
  end

  # Asserts the page names scheme on its html element and as its favicon.
  def assert_rag_scheme(scheme)
    body = last_response.body
    assert_includes body, %(<html lang="en" data-rag-scheme="#{scheme}">)
    assert_includes body, %(<link rel="icon" href="/images/favicon/#{scheme}.ico">)
  end

end
