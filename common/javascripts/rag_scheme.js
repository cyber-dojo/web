// Wrapped so nothing but its one global leaks into the scope the apps'
// concatenated asset bundles share.
(() => {
'use strict';

// The page's rag_scheme (the colours of its red/amber/green traffic-lights)
// is the data-rag-scheme attribute of its <html> element, which the server
// renders. Every traffic-light image the page shows carries a data-rag-image
// attribute naming it, so cdRagScheme.set can switch it to another scheme.
window.cdRagScheme = {
  // Returns the page's rag_scheme, eg for a link that opens another page in it.
  // A page with no rag_scheme throws.
  name: () => scheme(),

  // Returns the src and data-rag-image attributes of the traffic-light image
  // called name, eg 'red' or 'marker_amber', in the page's rag_scheme
  // directory, for a jQuery $('<img>', {...}). A page with no rag_scheme throws.
  attrs: (name) => attrs(name),

  // Returns the same attributes as attrs, as markup for an <img> built
  // from a string.
  attrsHtml: (name) => Object.entries(attrs(name)).map(([key, value]) => `${key}='${value}'`).join(' '),

  // Returns the page's rag_scheme's red, amber and green master colours, in
  // that order, from the --rag-* variables the stylesheet sets for it, eg for
  // drawing on a canvas, which cannot use CSS variables.
  colours: () => {
    const style = getComputedStyle(document.documentElement);
    return ['red', 'amber', 'green'].map((colour) => style.getPropertyValue(`--rag-${colour}`).trim());
  },

  // Switches the page to scheme: its <html> attribute, every traffic-light
  // image, and its favicon.
  set: (name) => {
    document.documentElement.dataset.ragScheme = name;
    document.querySelectorAll('img[data-rag-image]').forEach((img) => {
      img.setAttribute('src', src(name, img.dataset.ragImage));
    });
    document.querySelector('link[rel=icon]').setAttribute('href', `/images/favicon/${name}.ico`);
  }
};

// Returns the src and data-rag-image attributes of the traffic-light image
// called name, in the page's rag_scheme directory.
const attrs = (name) => ({ src: src(scheme(), name), 'data-rag-image': name });

// Returns the src of the traffic-light image called name in scheme's directory.
const src = (scheme, name) => `/images/traffic-light/${scheme}/${name}.png`;

// Returns the page's rag_scheme.
const scheme = () => {
  const name = document.documentElement.dataset.ragScheme;
  if (!name) {
    throw new Error('<html> has no data-rag-scheme');
  }
  return name;
};
})();
