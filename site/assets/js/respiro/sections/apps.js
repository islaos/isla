// The web apps diagram: switches between Isla's one shared engine and one engine per app.
(function () {
  'use strict';

  const box = document.getElementById('stackv');
  const seg = box.querySelector('.seg');
  const buttons = [...seg.querySelectorAll('button')];
  seg.hidden = false;
  buttons.forEach((b) => {
    b.addEventListener('click', () => {
      box.dataset.mode = b.dataset.mode;
      window.Motion.track('tab_select', { tab_group: 'engine', tab: b.dataset.mode });
      buttons.forEach((o) => o.setAttribute('aria-pressed', String(o === b)));
    });
  });
})();
