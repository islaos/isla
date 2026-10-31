// The hero's desk before the explorer loads: its resting pill, its scale, the coach chips, and the loader that fetches the explorer on first intent.
(function () {
  'use strict';

  const { Island } = window.Isla;
  const { $, now } = window.IslaSite;

  const root = $('#explorer');
  const screen = $('#ex-screen');
  const deskEl = $('#ex-desk');
  const coach = $('#ex-coach');
  const phoneQuery = window.matchMedia('(max-width: 720px)');
  const island = new Island($('#ex-isla'), { scale: 1 });
  island.define('compact', { minimal: true, time: now() });
  island.show('compact');
  island.settle();
  window.IslaSite.islands.push(island);

  // The desk's own size: wide on a computer, portrait on a phone; scaled to its column.
  const desk = { root, screen, el: deskEl, under: $('#ex-under'), over: $('#ex-over'), island, phone: false, W: 1200, H: 720, k: 1 };
  desk.fit = () => {
    desk.phone = phoneQuery.matches;
    desk.W = desk.phone ? 640 : 1200;
    desk.H = desk.phone ? 800 : 720;
    root.toggleAttribute('data-phone', desk.phone);
    desk.k = screen.clientWidth / desk.W;
    deskEl.style.setProperty('--k', desk.k.toFixed(4));
  };
  desk.fit();
  window.IslaSite.stages.push(desk.fit);
  phoneQuery.addEventListener('change', () => {
    desk.fit();
    if (desk.ready) window.IslaExplorer.reflow();
  });

  // The coach chips: once per visit, gone at the first interaction.
  const SEEN = 'islaos-coach-seen';
  let seen = true;
  try {
    seen = sessionStorage.getItem(SEEN) === '1';
  } catch (e) {
    seen = false;
  }
  coach.hidden = seen || desk.phone;
  desk.dismissCoach = () => {
    if (coach.hidden) return;
    coach.hidden = true;
    try {
      sessionStorage.setItem(SEEN, '1');
    } catch (e) {
      /* storage may be off: the chips just come back next visit */
    }
  };

  // The explorer's scripts and stylesheet wait in a template; inserted in
  // order (async off), they run once, then `IslaExplorer.start` takes over.
  let loading = null;
  desk.load = () => {
    if (loading) return loading;
    const parts = Array.from($('template[data-lazy="explorer"]', root).content.children);
    loading = new Promise((resolve, reject) => {
      let last = null;
      for (const part of parts) {
        const el = document.createElement(part.tagName);
        if (part.tagName === 'SCRIPT') {
          el.src = part.getAttribute('src');
          el.async = false;
          last = el;
        } else {
          el.rel = 'stylesheet';
          el.href = part.getAttribute('href');
        }
        document.head.append(el);
      }
      last.addEventListener('load', () => resolve(window.IslaExplorer));
      last.addEventListener('error', reject);
    });
    return loading;
  };
  // Asks the explorer for `action` ('map', 'simulate', 'list', 'panel', or a feature id), loading it first.
  desk.go = (action, detail) => {
    desk.dismissCoach();
    return desk.load().then((X) => X.start(action, detail));
  };

  // Intent: the pointer over the desk, focus inside it, or the browser idle after load.
  root.addEventListener('pointerenter', () => desk.load(), { once: true });
  root.addEventListener('focusin', () => desk.load(), { once: true });
  window.addEventListener('load', () => {
    const save = navigator.connection && navigator.connection.saveData;
    if (!save && 'requestIdleCallback' in window) requestIdleCallback(() => desk.load(), { timeout: 4000 });
  });

  $('#ex-map').addEventListener('click', () => desk.go('map'));
  $('#ex-sim').addEventListener('click', () => desk.go('simulate'));
  $('#ex-list').addEventListener('click', () => desk.go('list'));
  island.body.addEventListener('click', () => !desk.ready && desk.go('panel'));
  island.body.addEventListener(
    'wheel',
    (e) => {
      if (desk.ready) return;
      e.preventDefault();
      desk.go('glances', { delta: Math.sign(e.deltaY || e.deltaX) });
    },
    { passive: false }
  );
  // While the desk is on screen: `/` opens the map, and the resting pill's
  // clock keeps time (every 15 s, as the navigation island's).
  let inView = false;
  let clock = 0;
  const tick = () => island.body.querySelectorAll('.i-c-clock').forEach((c) => (c.textContent = now()));
  new IntersectionObserver(([entry]) => {
    inView = entry.isIntersecting;
    clearInterval(clock);
    if (!inView) return;
    tick();
    clock = setInterval(tick, 15000);
  }).observe(screen);
  document.addEventListener('keydown', (e) => {
    if (desk.ready || e.key !== '/' || !inView || e.ctrlKey || e.metaKey || e.altKey) return;
    const t = e.target;
    if (t instanceof HTMLInputElement || t instanceof HTMLTextAreaElement || t.isContentEditable) return;
    e.preventDefault();
    desk.go(desk.phone ? 'list' : 'map');
  });

  // The chapters' "Play in the demo" buttons: back up to the desk, then play.
  document.addEventListener('click', (e) => {
    const b = e.target.closest('[data-play]');
    if (!b) return;
    screen.scrollIntoView({ block: 'center', behavior: window.Isla.reduced() ? 'auto' : 'smooth' });
    desk.go(b.dataset.play);
  });

  window.IslaSite.desk = desk;
})();
