// The memory bars. Runs after island.js (window.Respiro).
(function () {
  'use strict';

  const { $ } = window.Respiro;

  // The memory bars fill once when seen.
  function watchMem() {
    const io = new IntersectionObserver(
      (es) =>
        es.forEach((e) => {
          if (e.isIntersecting) {
            e.target.classList.add('seen');
            io.disconnect();
          }
        }),
      { threshold: 0.4 },
    );
    io.observe($('#mem'));
  }

  watchMem();
})();
