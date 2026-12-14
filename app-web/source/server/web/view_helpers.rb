require_relative 'rag_scheme'

module Web
  # View helpers every app supplies, because the views are shared: the review
  # partials render from the review page and from the kata edit page's review
  # mode, so whichever app serves them must supply these.
  module ViewHelpers
    # Returns the src and data-rag-image attributes of the traffic-light
    # image called name, in the page's rag_scheme directory. data-rag-image
    # lets cdRagScheme.set switch the image to another rag_scheme in place.
    def traffic_light_attrs(name)
      src = RagScheme.image_src(@rag_scheme, name)
      %(src="#{src}" data-rag-image="#{name}")
    end

    # Renders the partial view called name, whose file is name's last part
    # with a leading underscore, without a layout.
    def partial(name)
      parts = name.split('/')
      parts[-1] = "_#{parts[-1]}"
      erb :"#{parts.join('/')}", layout: false
    end

    # Returns str escaped for a single- or double-quoted JavaScript string
    # literal, with every line ending as an escaped \n.
    def j(str)
      str.to_s
         .gsub('\\') { '\\\\' }
         .gsub("\r\n") { '\\n' }
         .gsub("\n") { '\\n' }
         .gsub("\r") { '\\n' }
         .gsub('"') { '\\"' }
         .gsub("'") { "\\'" }
    end
  end
end
