# frozen_string_literal: true

module Web
  # The colours of the red/amber/green traffic-lights.
  # 2020 is more luminous, its red and green matching other tools.
  # 2026 is more muted, its amber and green distinct for colour-blind users.
  # The names match saver's rag_scheme option values and nginx's
  # images/traffic-light/<scheme>/ and images/favicon/<scheme>.ico.
  module RagScheme
    NAMES = %w[2020 2026].freeze
    DEFAULT = '2020'

    # Returns the rag_scheme a page opened in a browser shows: the
    # rag_scheme param, else the rag_scheme cookie, else DEFAULT.
    # Both come from the browser, so an unknown one gets DEFAULT rather
    # than failing the page.
    def self.from_browser(params, cookies)
      name = params.fetch('rag_scheme') { cookies.fetch('rag_scheme', DEFAULT) }
      NAMES.include?(name) ? name : DEFAULT
    end

    # Returns the src of the traffic-light image called name in scheme's
    # directory. scheme is one of NAMES: saver validates a kata's saved
    # rag_scheme, and from_browser validates a browser's.
    def self.image_src(scheme, name)
      "/images/traffic-light/#{scheme}/#{name}.png"
    end
  end
end
