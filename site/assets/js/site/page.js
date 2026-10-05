// Page-wide wiring: the memory chart toggle, font remeasure, tagline, resize.
(function () {
  'use strict';

  const { reduced } = window.Isla;
  const { $, $$, stages, islands, drawGraph, hero } = window.IslaSite;

  // The memory comparison: one toggle between open and in the background.
  const chart = $('#weigh-chart');
  const views = $$('.weigh-view button');
  views.forEach((b) =>
    b.addEventListener('click', () => {
      chart.dataset.view = b.dataset.view;
      views.forEach((o) => o.setAttribute('aria-checked', o === b ? 'true' : 'false'));
    })
  );
  document.fonts.ready.then(() => {
    islands.forEach((i) => i.remeasure());
    drawGraph();
  });

  // The tagline: words light up in reading order as they cross 60% of the viewport.
  function revealTagline() {
    const p = $('#tagline');
    const words = p.textContent.trim().split(/\s+/);
    p.textContent = '';
    words.forEach((w, i) => {
      const span = document.createElement('span');
      span.className = 'w';
      span.textContent = w;
      p.append(span, i < words.length - 1 ? ' ' : '');
    });
    const spans = $$('.w', p);
    if (reduced()) return spans.forEach((s) => s.classList.add('on'));
    const io = new IntersectionObserver(
      (entries) => {
        const fresh = entries.filter((e) => e.isIntersecting).map((e) => e.target);
        fresh.sort((a, b) => spans.indexOf(a) - spans.indexOf(b));
        fresh.forEach((s, i) => {
          s.style.transitionDelay = i * 70 + 'ms';
          s.classList.add('on');
          io.unobserve(s);
        });
      },
      { rootMargin: '0px 0px -40% 0px' }
    );
    spans.forEach((s) => io.observe(s));
  }
  revealTagline();

  let resizeFrame = 0;
  window.addEventListener('resize', () => {
    cancelAnimationFrame(resizeFrame);
    resizeFrame = requestAnimationFrame(() => {
      stages.forEach((fit) => fit());
      hero.top.refitScale();
    });
  });

  // Turning on reduced motion mid visit stops the tour; springs snap anyway.
  window.matchMedia('(prefers-reduced-motion: reduce)').addEventListener('change', (e) => {
    if (e.matches) hero.setPlaying(false);
  });
})();
