// Past the hero an island hangs from the top of the browser as the page's navigation: one workspace per chapter, the lens on the one you are reading.
(function () {
  'use strict';

  const { Island, reduced } = window.Isla;
  const { $, $$, now, islands } = window.IslaSite;

  const host = $('#topisla');
  const chapters = $$('[data-chapter-nav]');
  const goTo = (el) => el.scrollIntoView({ behavior: reduced() ? 'auto' : 'smooth' });

  // Life size, unless a phone is narrower than one workspace per chapter.
  const fit = (width) => Math.min(1, (window.innerWidth - 16) / (width + 18));
  const top = new Island(host, { fit });
  top.define('nav', {
    view: 'compact',
    time: now(),
    workspaces: chapters.map((c, i) => ({ label: i + 1, title: c.dataset.chapterNav })),
    onPick: (i) => goTo(chapters[i]),
  });
  top.show('nav');
  top.settle();
  islands.push(top);

  // Hidden over the hero, where the desk has its own pill.
  new IntersectionObserver(([entry]) => {
    const inHero = entry.isIntersecting || entry.boundingClientRect.top > 0;
    host.classList.toggle('is-away', inHero);
    host.inert = inHero;
  }).observe($('.hero-sentinel'));

  const active = new IntersectionObserver(
    (entries) => {
      for (const entry of entries) {
        if (entry.isIntersecting) top.views.nav.strip.setActive(chapters.indexOf(entry.target));
      }
    },
    { rootMargin: '-45% 0px -50% 0px' }
  );
  chapters.forEach((c) => active.observe(c));

  // Keep the clock honest while the island shows.
  setInterval(() => {
    if (!host.classList.contains('is-away')) $$('.i-c-clock', host).forEach((c) => (c.textContent = now()));
  }, 15000);
  window.addEventListener('resize', () => top.refitScale());
})();
