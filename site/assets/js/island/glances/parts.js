// Helpers the glance rows, cards, minis and quick actions share: sample defaults, the ring, mm:ss, card heads, buttons and the timer and media models.
(function () {
  'use strict';

  const { h, glyph, rv, G } = window.Isla;
  const SVG = 'http://www.w3.org/2000/svg';

  // Every glance takes the whole sample object as `d` and picks its keys;
  // a missing key falls back to the page's shared SAMPLE, read lazily
  // since the page scripts load after the island's.
  const SAMPLE = () => (window.IslaSite && window.IslaSite.SAMPLE) || {};
  const pick = (d, key) => (d && d[key] !== undefined ? d[key] : SAMPLE()[key]);
  const clock = (d) => (d && d.time) || '13:42';

  // A track and an accent arc that empties clockwise (Ring.qml).
  function ring(size, fraction, cls) {
    const svg = document.createElementNS(SVG, 'svg');
    svg.setAttribute('viewBox', '0 0 40 40');
    svg.setAttribute('width', size);
    svg.setAttribute('height', size);
    svg.setAttribute('class', 'g-ring' + (cls ? ' ' + cls : ''));
    svg.setAttribute('aria-hidden', 'true');
    svg.innerHTML =
      '<circle class="g-ring-track" cx="20" cy="20" r="17" pathLength="100" />' +
      '<circle class="g-ring-arc" cx="20" cy="20" r="17" pathLength="100" />';
    const arc = svg.lastChild;
    svg.set = (f) => {
      const v = Math.max(0, Math.min(1, f)) * 100;
      arc.setAttribute('stroke-dasharray', v.toFixed(2) + ' 100');
    };
    svg.set(fraction);
    return svg;
  }

  const pad = (n) => String(n).padStart(2, '0');
  const mmss = (s) => pad(Math.floor(Math.max(0, s) / 60)) + ':' + pad(Math.floor(Math.max(0, s) % 60));
  // `hh:mm` plus some minutes, for "ends at".
  function addMinutes(hm, min) {
    const [hh, mm] = hm.split(':').map(Number);
    const t = (hh * 60 + mm + min) % 1440;
    return pad(Math.floor(t / 60)) + ':' + pad(t % 60);
  }

  function setGlyph(node, name) {
    node.textContent = G[name];
  }

  function button(cls, children, label, onClick) {
    const b = h('button', cls, children);
    b.type = 'button';
    if (label) b.setAttribute('aria-label', label);
    b.addEventListener('click', (e) => {
      e.stopPropagation();
      if (onClick) onClick(e);
    });
    return b;
  }

  // The head every card opens with: a round glyph, title and subtitle, an
  // optional trailing note and the Close chevron.
  function cardHead(o) {
    const close = button('g-close', glyph('chevron_up'), 'Close', o.onClose);
    return rv(
      h('div', 'g-head', [
        h('span', 'g-head-ico', glyph(o.icon)),
        h('div', 'g-head-text', [h('b', null, o.title), h('span', null, o.sub)]),
        o.tail ? h('span', 'g-head-tail', o.tail) : null,
        close,
      ]),
      60,
      '0.97'
    );
  }
  const box = (cls, children, delay) => rv(h('div', 'g-box ' + cls, children), delay, '0.97');

  // The timer the Timer glance shows: { label, total, left, running, done,
  // idle }. `running` defaults to true (the sample is a tea timer counting
  // down); `idle` is a reset timer waiting for a start.
  const timerOf = (d) => pick(d, 'timer') || { label: 'Timer', total: 300, left: 300 };
  const running = (t) => !t.done && t.running !== false && t.left > 0;
  // Tells the stage what changed (and what to announce); returns `said`.
  const changed = (d, kind, said) => {
    if (d && typeof d.changed === 'function') d.changed(kind, said);
    return said;
  };
  const timer = {
    toggle(d) {
      const t = timerOf(d);
      if (t.done) Object.assign(t, { done: false, left: t.total, running: false });
      t.running = !running(t);
      t.idle = false;
      return changed(d, 'timer', t.running ? 'Timer resumed' : 'Timer paused');
    },
    add(d) {
      const t = timerOf(d);
      t.left += 60;
      t.total = Math.max(t.total, t.left);
      if (t.done) Object.assign(t, { done: false, running: true });
      return changed(d, 'timer', 'Added 1 min, ' + mmss(t.left) + ' left');
    },
    reset(d) {
      const t = timerOf(d);
      Object.assign(t, { left: t.total, running: false, done: false, idle: true });
      return changed(d, 'timer', 'Timer reset to ' + mmss(t.total));
    },
    start(d, min) {
      const t = timerOf(d);
      Object.assign(t, { total: min * 60, left: min * 60, running: true, done: false, idle: false });
      return changed(d, 'timer', 'Timer started, ' + min + ' min');
    },
  };

  // Media: `d.playing` (default true) is shared with the Lyrics glance.
  const playing = (d) => !d || d.playing !== false;
  const media = {
    toggle(d) {
      d.playing = !playing(d);
      return changed(d, 'media', d.playing ? 'Playing' : 'Paused');
    },
    like(d) {
      d.liked = !d.liked;
      return changed(d, 'media', d.liked ? 'Liked' : 'Like removed');
    },
  };

  window.IslaParts.glance = {
    pick,
    clock,
    ring,
    mmss,
    addMinutes,
    setGlyph,
    button,
    cardHead,
    box,
    timerOf,
    running,
    timer,
    playing,
    media,
    changed,
  };
})();
