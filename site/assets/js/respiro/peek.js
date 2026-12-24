// What the fixed pill shows. It never covers what is being read: wide only at the top of the page, a
// small tab once you scroll, opening to the section's state on hover, focus or tap. Runs after
// island.js (window.Respiro); publishes Respiro.follow(pill), which page.js calls.
(function () {
  'use strict';

  const { $, $$ } = window.Respiro;
  let fixed;
  let section = 'restmusic';
  let open = false;
  const atTop = () => window.scrollY < 48;

  function show() {
    const resting = atTop() ? 'restmusic' : 'tab';
    const id = open && section !== 'edge' ? section : resting;
    if (fixed.state === id) return;
    fixed.clear();
    fixed.set(id);
  }

  // The section in the middle of the window decides what the pill says when asked.
  function watchSections() {
    const io = new IntersectionObserver(
      (es) =>
        es
          .filter((e) => e.isIntersecting)
          .forEach((e) => {
            section = e.target.id === 'top' ? 'music' : e.target.dataset.pill || section;
            if (open) show();
          }),
      { rootMargin: '-48% 0px -48% 0px' },
    );
    $$('section[data-pill], #top').forEach((s) => io.observe(s));
  }

  function wirePeek() {
    const hit = $('#pill-peek');
    const set = (on) => {
      open = on;
      hit.setAttribute('aria-expanded', String(on));
      show();
    };
    hit.addEventListener('pointerenter', (e) => e.pointerType === 'mouse' && set(true));
    hit.addEventListener('pointerleave', (e) => e.pointerType === 'mouse' && set(false));
    hit.addEventListener('click', (e) => set(e.pointerType === 'mouse' ? true : !open));
    hit.addEventListener('focus', () => hit.matches(':focus-visible') && set(true));
    hit.addEventListener('blur', () => set(false));
    let was = atTop();
    window.addEventListener(
      'scroll',
      () => {
        if (atTop() === was) return;
        was = atTop();
        set(false);
      },
      { passive: true },
    );
  }

  window.Respiro.atTop = atTop;
  window.Respiro.follow = (pill) => {
    fixed = pill;
    watchSections();
    wirePeek();
  };
})();
