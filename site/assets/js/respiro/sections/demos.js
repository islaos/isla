// The features' interactive pieces: each [data-demo="name"] loads assets/js/demos/<name>.js only when
// it comes near the view, so a visitor who never gets there pays nothing. Their markup is already in
// the page (partials/demos/); the script only adds behaviour. Runs after island.js (window.Respiro).
(function () {
  'use strict';

  const { $$ } = window.Respiro;
  const used = new Set();

  // One `demo_piece` per piece and page view, on the first thing done with it.
  window.Respiro.used = (piece) => {
    if (used.has(piece)) return;
    used.add(piece);
    window.Motion.track('demo_piece', { piece });
  };

  function load(box) {
    const script = document.createElement('script');
    script.src = `/assets/js/demos/${box.dataset.demo}.js`;
    document.head.append(script);
  }

  if (!('IntersectionObserver' in window)) {
    $$('[data-demo]').forEach(load);
    return;
  }
  const io = new IntersectionObserver(
    (entries) =>
      entries
        .filter((e) => e.isIntersecting)
        .forEach((e) => {
          io.unobserve(e.target);
          load(e.target);
        }),
    { rootMargin: '240px 0px' },
  );
  $$('[data-demo]').forEach((box) => io.observe(box));
})();
