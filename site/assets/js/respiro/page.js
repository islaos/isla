// The landing page's pills: the fixed pill that follows the section in view, a day with the island
// and the outro pill. Runs after island.js (window.Respiro); publishes Respiro.fixed for waitlist.js.
(function () {
  'use strict';

  const { $, $$, still, keysHTML, Island, contours, SH, MAXW } = window.Respiro;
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

  // Arrow keys, Home and End move between tabs.
  function roving(list, ids, pick) {
    list.addEventListener('keydown', (e) => {
      const k = { ArrowRight: 1, ArrowDown: 1, ArrowLeft: -1, ArrowUp: -1 }[e.key];
      if (!k && e.key !== 'Home' && e.key !== 'End') return;
      e.preventDefault();
      const i = ids.indexOf($('[aria-selected="true"]', list).dataset.v);
      const n = e.key === 'Home' ? 0 : e.key === 'End' ? ids.length - 1 : (i + k + ids.length) % ids.length;
      pick(ids[n], true);
    });
  }

  // A day with the island: each step sets the fixed pill to its moment.
  const DAY = [
    { id: 'rest', time: '08:58', title: 'Morning. Just the clock.', keys: [], text: 'Nothing is happening, so the island is the time and nothing else. No bar of icons, no tray to read.' },
    { id: 'switch', time: '09:12', title: 'You switch the system.', keys: [], text: 'A rebuild shows its progress in the pill while you keep working, then a quiet card: Switched at 09:12.' },
    { id: 'meeting', time: '09:50', title: 'A call in ten minutes.', keys: ['Super', 'Alt', 'J'], text: 'The countdown starts on the pill. Two minutes before, the waiting room opens with who accepted and a Join button.' },
    { id: 'message', time: '11:04', title: 'A message you can answer in place.', keys: [], text: 'Slack and WhatsApp take a reply right in the notification. Type, press Enter, and it goes out without opening the app.' },
    { id: 'music', time: '14:30', title: 'Music, while you work.', keys: ['Super', 'S'], text: 'A new song peeks out for a moment, then folds back to the clock with its cover and a small wave.' },
    { id: 'control', time: '18:10', title: 'Evening. Night light on.', keys: ['Super', 'C'], text: 'The Control center grows out of the same pill: Wi-Fi, Bluetooth, night light, sound and brightness, one key away.' },
  ];
  let fixedIsl;
  let outroIsl;

  function buildDay() {
    $('#daysteps').innerHTML = DAY.map(
      (d, i) =>
        `<article class="step" data-i="${i}" id="step-${d.id}" aria-labelledby="st-${d.id}"><time class="num">${d.time}</time><h3 id="st-${d.id}">${d.title}</h3><p>${d.text}</p>${d.keys.length ? `<span class="keys">${keysHTML(d.keys)}</span>` : ''}</article>`
    ).join('');
    const tabs = $('#daytabs');
    tabs.innerHTML = DAY.map(
      (d, i) =>
        `<button type="button" role="tab" aria-selected="${i === 0}" tabindex="${i === 0 ? 0 : -1}" data-v="${d.id}" aria-controls="step-${d.id}">${d.time}</button>`
    ).join('');
    const go = (id, focus) => {
      $('#step-' + id).scrollIntoView({ behavior: still() ? 'auto' : 'smooth', block: 'center' });
      if (focus) $(`[data-v="${id}"]`, tabs).focus();
    };
    tabs.addEventListener('click', (e) => {
      const b = e.target.closest('button');
      if (b) go(b.dataset.v);
    });
    roving(
      tabs,
      DAY.map((d) => d.id),
      go
    );
  }
  function dayStep(i) {
    const d = DAY[i];
    $$('.step').forEach((s) => s.classList.toggle('on', +s.dataset.i === i));
    $$('#daytabs button').forEach((b) => {
      const on = b.dataset.v === d.id;
      b.setAttribute('aria-selected', on);
      b.tabIndex = on ? 0 : -1;
    });
    fixedIsl.clear();
    fixedIsl.busy = false;
    fixedIsl.fixedClock = true;
    fixedIsl.setClock(d.time);
    if (fixedIsl.state !== d.id) fixedIsl.set(d.id);
  }

  // The fixed pill follows the section in the middle of the window.
  function watchSections() {
    const io = new IntersectionObserver(
      (es) => {
        for (const e of es) {
          if (!e.isIntersecting) continue;
          const el = e.target;
          if (el.classList.contains('step')) {
            dayStep(+el.dataset.i);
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
    $$('.sw-txt').forEach((e) => (e.textContent = `building ${n} of 1203`));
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
    // Capped at 1.25 so the opening's music peek stays clear of the header nav at desktop widths.
    fixedIsl.scale(Math.max(0.5, Math.min(1.25, (vw - 16) / (MAXW * 0.92 + 2 * SH))));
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
