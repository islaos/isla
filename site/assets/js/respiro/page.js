// The landing page's pills: the outro pill and the fixed one, which follows the page (peek.js). Runs
// after island.js and peek.js (window.Respiro); publishes Respiro.fixed.
(function () {
  'use strict';

  const { $, $$, Island, contours, STATES, SH, MAXW, atTop } = window.Respiro;
  const { allows, still } = window.Motion;
  const root = document.documentElement;

  // The clock in the pill is the visitor's own time.
  const hhmm = (d) => String(d.getHours()).padStart(2, '0') + ':' + String(d.getMinutes()).padStart(2, '0');
  let islands = [];
  const tickClock = () => islands.forEach((i) => i.setClock(hhmm(new Date())));

  let fixed, outro;
  // The rebuild in the switch view counts up while it shows.
  let swN = 412;
  function tickSwitch() {
    if (still() || !allows('shimmer') || !$('.isl-c.on[data-s="switch"]')) return;
    swN = swN >= 1203 ? 380 : swN + 7 + Math.floor(Math.random() * 9);
    const n = Math.min(swN, 1203);
    $$('.sw-txt').forEach((e) => (e.textContent = window.I18N.t('v.building', { n, total: 1203 })));
    $$('.sw-bar').forEach((e) => (e.style.transform = `scaleX(${(n / 1203).toFixed(3)})`));
  }

  // Once the page has loaded, fetch the other theme's hero art too, so the toggle swaps without a gap.
  const warmOtherArt = () => $$('.hero-art img[loading="lazy"]').forEach((img) => (img.loading = 'eager'));

  function layout() {
    const vw = root.clientWidth;
    const os = Math.min((vw - 16) / (360 + 2 * SH), 1.3);
    outro.scale(os);
    contours($('#outro-contours'), { w: 120, h: 32, r: 16, ps: os, n: 10, gap: 18 });
    // nav.js gets the resting pill's reach, so the header keeps the same links as on the other pages.
    const ps = Math.max(0.5, Math.min(1.25, (vw - 16) / (MAXW * 0.92 + 2 * SH)));
    fixed.scale(ps);
    window.dispatchEvent(new CustomEvent('isla:pill', { detail: (STATES.restmusic.w / 2 + SH) * ps }));
  }

  outro = new Island($('#isl-outro'));
  fixed = new Island($('#isl-fixed'));
  islands = [outro, fixed];
  window.Respiro.fixed = fixed;
  tickClock();
  setInterval(tickClock, 15000);
  setInterval(tickSwitch, 700);
  layout();
  if (atTop()) fixed.respiro();
  else fixed.set('tab', true);
  outro.set('restmusic', true);
  window.Respiro.follow(fixed);
  let rt;
  window.addEventListener('resize', () => {
    clearTimeout(rt);
    rt = setTimeout(layout, 120);
  });
  if (document.readyState === 'complete') warmOtherArt();
  else window.addEventListener('load', warmOtherArt, { once: true });
})();
