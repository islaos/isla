// The row of pills in the features section: each is the island holding one state, scaled down
// where its screen is narrower than the pill. Runs after island.js (window.Respiro).
(function () {
  'use strict';

  const { $$, Island, STATES, SH } = window.Respiro;

  const pills = $$('.isl[data-view]').map((host) => {
    const isl = new Island(host);
    isl.set(host.dataset.view, true);
    isl.setClock('09:41');
    return isl;
  });

  function fit() {
    pills.forEach((isl) => {
      const room = isl.host.parentElement.clientWidth - 16;
      isl.scale(Math.min(1, room / (STATES[isl.state].w + 2 * SH)));
    });
  }

  let frame = 0;
  fit();
  window.addEventListener('resize', () => {
    cancelAnimationFrame(frame);
    frame = requestAnimationFrame(fit);
  });
})();
