// Brand kit for the artwork, part 4: fills the artwork's declarative placeholders with pills, wordmarks and lockups.
// Extends window.Isla with place() and hydrate().
(function () {
  'use strict';

  const { S, f, statePill, wordmarkHTML, lockupH } = window.Isla;

  // A scaled pill in a box sized to its scaled footprint.
  function place(el, html, st, k) {
    el.innerHTML = `<div style="transform:scale(${k});transform-origin:0 0;width:${st.w + 2 * S.shoulder}px">${html}</div>`;
    el.style.width = f((st.w + 2 * S.shoulder) * k) + 'px';
    el.style.height = f(st.h * k) + 'px';
  }

  // Fill the placeholders inside root:
  //   [data-pill="state"] data-k   a state pill with its content, scaled
  //   [data-wm]                    the kerned wordmark
  //   [data-lockup] data-m         the horizontal lockup, mark m px tall
  function hydrate(root = document) {
    root.querySelectorAll('[data-pill]').forEach((el) => {
      const name = el.dataset.pill;
      place(el, statePill(name), S.states[name], +el.dataset.k || 1);
    });
    root.querySelectorAll('[data-wm]').forEach((el) => (el.innerHTML = wordmarkHTML()));
    root.querySelectorAll('[data-lockup]').forEach((el) => (el.innerHTML = lockupH(+el.dataset.m || 64)));
  }

  Object.assign(window.Isla, { place, hydrate });
})();
