// The landing page's pills: the fixed pill that follows the section in view and the outro pill.
// Runs after island.js and day.js (window.Respiro); publishes Respiro.fixed.
(function () {
  'use strict';

  const { $, $$, Island, contours, STATES, SH, MAXW, buildDay, dayStep } = window.Respiro;
  const root = document.documentElement;

  // The clock in the pill is the visitor's own time.
  const hhmm = (d) => String(d.getHours()).padStart(2, '0') + ':' + String(d.getMinutes()).padStart(2, '0');
  let islands = [];
  function tickClock() {
    const t = hhmm(new Date());
    islands.forEach((i) => {
      if (!i.fixedClock) i.setClock(t);
    });
  }

  let fixedIsl;
  let outroIsl;

  // The fixed pill follows the section in the middle of the window.
  function watchSections() {
    const io = new IntersectionObserver(
      (es) => {
        for (const e of es) {
          if (!e.isIntersecting) continue;
          const el = e.target;
          if (el.classList.contains('step')) {
            dayStep(fixedIsl, +el.dataset.i);
            continue;
          }
          fixedIsl.fixedClock = false;
          tickClock();
          if (el.id === 'top' && fixedIsl.opening) continue;
          const want = el.id === 'top' ? 'restmusic' : el.dataset.pill;
          fixedIsl.want = want;
          if (want && fixedIsl.state !== want && !fixedIsl.busy) {
            fixedIsl.clear();
            fixedIsl.set(want);
          }
        }
      },
      { rootMargin: '-48% 0px -48% 0px' }
    );
    $$('.step, section[data-pill], #top').forEach((s) => io.observe(s));
  }

  // The rebuild in the switch view counts up while it shows.
  let swN = 412;
  function tickSwitch() {
    if (fixedIsl.state !== 'switch') return;
    swN = swN >= 1203 ? 380 : swN + 7 + Math.floor(Math.random() * 9);
    const n = Math.min(swN, 1203);
    $$('.sw-txt').forEach((e) => (e.textContent = window.I18N.t('v.building', { n, total: 1203 })));
    $$('.sw-bar').forEach((e) => (e.style.transform = `scaleX(${(n / 1203).toFixed(3)})`));
  }


  // Once the page has loaded, fetch the other theme's hero art too, so the toggle swaps without a gap.
  function warmOtherArt() {
    $$('.hero-art img[loading="lazy"]').forEach((img) => {
      img.loading = 'eager';
    });
  }

  function layout() {
    const vw = root.clientWidth;
    const cap = (vw - 16) / (360 + 2 * SH);
    const os = Math.min(cap, 1.3);
    outroIsl.scale(os);
    contours($('#outro-contours'), { w: 120, h: 32, r: 16, ps: os, n: 10, gap: 18 });
    // Smaller below 1280px, where the opening's music peek would crowd the header; nav.js gets its reach.
    const cap1 = vw >= 720 && vw < 1280 ? 1 : 1.25;
    const ps = Math.max(0.5, Math.min(cap1, (vw - 16) / (MAXW * 0.92 + 2 * SH)));
    fixedIsl.scale(ps);
    window.dispatchEvent(new CustomEvent('isla:pill', { detail: (STATES.music.w / 2 + SH) * ps }));
  }

  outroIsl = new Island($('#isl-outro'));
  fixedIsl = new Island($('#isl-fixed'));
  islands = [outroIsl, fixedIsl];
  window.Respiro.fixed = fixedIsl;
  tickClock();
  setInterval(tickClock, 15000);
  setInterval(tickSwitch, 700);
  buildDay();
  watchSections();
  layout();
  fixedIsl.respiro();
  outroIsl.set('restmusic', true);
  let rt;
  window.addEventListener('resize', () => {
    clearTimeout(rt);
    rt = setTimeout(layout, 120);
  });
  if (document.readyState === 'complete') warmOtherArt();
  else window.addEventListener('load', warmOtherArt, { once: true });
})();
