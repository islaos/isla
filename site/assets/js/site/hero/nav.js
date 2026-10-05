// Past the hero, the island tucks in and becomes the page navigation.
(function () {
  'use strict';

  const { $, $$, now, hero } = window.IslaSite;
  const { top, topHost, tour, SECTIONS, runStep } = hero;

  // One workspace per section, the lens on the one you are reading.
  function setMode(mode) {
    if (tour.mode === mode) return;
    tour.mode = mode;
    if (mode === 'nav') {
      tour.token++;
      clearTimeout(tour.timer);
      tour.hovering = false;
      if (document.activeElement === hero.launcher.input) hero.launcher.input.blur();
      top.show('nav');
      topHost.setAttribute('aria-label', 'Isla, page sections');
    } else {
      topHost.setAttribute('aria-label', 'Isla, live recreation');
      top.show(tour.manual && !tour.playing ? (tour.manual === 'music' ? 'compact' : tour.manual) : 'compact');
      if (tour.playing) {
        tour.step = 0;
        runStep();
      }
    }
  }
  new IntersectionObserver(
    ([entry]) => setMode(entry.isIntersecting || entry.boundingClientRect.top > 0 ? 'hero' : 'nav'),
    { threshold: 0 }
  ).observe($('.hero-sentinel'));

  const sectionObserver = new IntersectionObserver(
    (entries) => {
      for (const entry of entries) {
        if (!entry.isIntersecting) continue;
        const i = SECTIONS.findIndex((s) => s.id === entry.target.id);
        if (i >= 0) top.views.nav.strip.setActive(i);
      }
    },
    { rootMargin: '-45% 0px -50% 0px' }
  );
  SECTIONS.forEach((s) => sectionObserver.observe(document.getElementById(s.id)));

  // Keep the clock honest.
  setInterval(() => {
    $$('.i-c-clock', topHost).forEach((c) => (c.textContent = now()));
  }, 15000);
})();
