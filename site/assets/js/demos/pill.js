// The pill explorer: a radio per state drives one island on a screen. A swipe or a sideways scroll over
// the screen steps through them, as on the real pill.
(function () {
  'use strict';

  const { Island, STATES, SH, used } = window.Respiro;
  const box = document.querySelector('[data-demo="pill"]');
  const screen = box.querySelector('.scr');
  const radios = [...box.querySelectorAll('input[type="radio"]')];
  const island = new Island(box.querySelector('.isl'));
  const now = () => new Date().toTimeString().slice(0, 5);

  function fit() {
    island.scale(Math.min(1.15, (screen.clientWidth - 16) / (STATES[island.state].w + 2 * SH)));
  }
  function show(input) {
    island.set(input.value);
    fit();
  }
  function step(by) {
    const at = radios.findIndex((r) => r.checked);
    const next = radios[(at + by + radios.length) % radios.length];
    next.checked = true;
    next.dispatchEvent(new CustomEvent('seg:sync', { bubbles: true }));
    show(next);
    used('pill');
  }

  radios.forEach((r) =>
    r.addEventListener('change', () => {
      show(r);
      used('pill');
    }),
  );

  let from = null;
  screen.addEventListener('pointerdown', (e) => (from = e.clientX));
  screen.addEventListener('pointercancel', () => (from = null));
  screen.addEventListener('pointerup', (e) => {
    if (from !== null) step(Math.abs(e.clientX - from) > 40 && e.clientX > from ? -1 : 1);
    from = null;
  });
  let quiet = 0;
  screen.addEventListener(
    'wheel',
    (e) => {
      if (Math.abs(e.deltaX) <= Math.abs(e.deltaY)) return;
      e.preventDefault();
      if (e.timeStamp < quiet) return;
      quiet = e.timeStamp + 450;
      step(Math.sign(e.deltaX));
    },
    { passive: false },
  );

  island.set('rest', true);
  island.setClock(now());
  fit();
  show(radios.find((r) => r.checked));
  window.addEventListener('resize', fit);
})();
