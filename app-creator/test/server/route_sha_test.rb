require_relative 'creator_test_base'

class RouteShaTest < CreatorTestBase

  # - - - - - - - - - - - - - - - - -

  qtest de3p23: %w[
    |GET /sha
    |has status 200
    |returns the 40-char git commit sha used to create the image
    |and nothing else
  ] do
    assert_get_200_json(key = 'sha') do |jr|
      assert_equal [key], jr.keys, last_response.body
      sha = jr[key]
      assert_equal ENV.fetch('SHA'), sha
      assert_match(/\A[0-9a-f]{40}\z/, sha)
    end
  end
end
