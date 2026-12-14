require_relative 'test_base'

class RagSchemeTest < TestBase

  # A dashboard takes its rag_scheme from the rag_scheme param, else the
  # rag_scheme cookie, else the default 2020. An unknown one gets the default.
  # Group LyQpFr is a standalone group in the baked saver test data.
  GROUP_ID = 'LyQpFr'

  test 'Rd5c01', %w(
  | a dashboard with no rag_scheme param and no rag_scheme cookie
  | renders the default 2020 rag_scheme on its html element and as its favicon
  ) do
    show(GROUP_ID)
    assert status?(200), "status=#{status}"
    assert_rag_scheme '2020'
  end

  test 'Rd5c02', %w(
  | a dashboard with no rag_scheme param renders the rag_scheme cookie
  ) do
    set_cookie 'rag_scheme=2026'
    show(GROUP_ID)
    assert status?(200), "status=#{status}"
    assert_rag_scheme '2026'
  end

  test 'Rd5c03', %w(
  | a dashboard renders the rag_scheme param in preference to the rag_scheme cookie
  ) do
    set_cookie 'rag_scheme=2020'
    show(GROUP_ID, rag_scheme: '2026')
    assert status?(200), "status=#{status}"
    assert_rag_scheme '2026'
  end

  test 'Rd5c04', %w(
  | a dashboard with an unknown rag_scheme param renders the default 2020 rag_scheme
  ) do
    show(GROUP_ID, rag_scheme: '2019')
    assert status?(200), "status=#{status}"
    assert_rag_scheme '2020'
  end

  test 'Rd5c05', %w(
  | a dashboard with an unknown rag_scheme cookie renders the default 2020 rag_scheme
  ) do
    set_cookie 'rag_scheme=2019'
    show(GROUP_ID)
    assert status?(200), "status=#{status}"
    assert_rag_scheme '2020'
  end

  private

  # Requests the show page of the group or cluster id, as a browser does.
  def show(id, params = {})
    get mounted_path("show/#{id}"), params, { 'HTTP_ACCEPT' => 'text/html' }
  end

  # Asserts the page names scheme on its html element and as its favicon.
  def assert_rag_scheme(scheme)
    body = last_response.body
    assert_includes body, %(<html lang="en" data-rag-scheme="#{scheme}">)
    assert_includes body, %(<link rel="icon" href="/images/favicon/#{scheme}.ico">)
  end

end
