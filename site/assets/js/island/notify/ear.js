// The ear: an arrival while the island is busy buds out from behind its edge on a goo neck, holds 3 s and slides back in.
(function () {
  'use strict';

  const { Spring, Ticker, reduced, h, glyph, appIcon } = window.Isla;
  const SVGNS = 'http://www.w3.org/2000/svg';
  // Gestures SPEC 2.5: 8 px from the island, an 18 px neck, a 3 s hold.
  const EAR = { gap: 8, neck: 18, hold: 3000, tetherDelay: 60, inkDelay: 100, settle: 520, gulp: 90, fade: 140 };
  const SHOULDER = 9; // px, the island's left shoulder before its body
  const clamp = (v, a, b) => Math.max(a, Math.min(b, v));
  const lerp = (a, b, t) => a + (b - a) * t;
  const layers = new WeakMap();
  let seq = 0;

  function setRect(el, x, y, w, hh, r) {
    el.setAttribute('x', x.toFixed(2));
    el.setAttribute('y', y.toFixed(2));
    el.setAttribute('width', Math.max(0, w).toFixed(2));
    el.setAttribute('height', Math.max(0, hh).toFixed(2));
    el.setAttribute('rx', Math.max(0, r).toFixed(2));
  }

  // The neck: an hourglass from the island to the ear whose waist is
  // thinner than its ends. Under the goo filter its ends become concave
  // fillets, and once the waist drops under about 5 px it breaks.
  function neckPath(A, B, t) {
    const inset = 8;
    const ax = clamp((B.l + B.r) / 2, A.l + inset, A.r - inset), ay = clamp((B.t + B.b) / 2, A.t + inset, A.b - inset);
    const bx = clamp(ax, B.l + inset, B.r - inset), by = clamp(ay, B.t + inset, B.b - inset);
    const dx = bx - ax, dy = by - ay, len = Math.hypot(dx, dy);
    if (len < 1 || t < 1) return '';
    const nx = -dy / len, ny = dx / len;
    const E = t * 1.5, co = (4 * t * 0.62 - E) / 6;
    const p = (x, y, k) => `${(x + nx * k).toFixed(2)} ${(y + ny * k).toFixed(2)}`;
    const m1x = lerp(ax, bx, 1 / 3), m1y = lerp(ay, by, 1 / 3), m2x = lerp(ax, bx, 2 / 3), m2y = lerp(ay, by, 2 / 3);
    return (
      `M${p(ax, ay, E / 2)} C${p(m1x, m1y, co)} ${p(m2x, m2y, co)} ${p(bx, by, E / 2)}` +
      ` L${p(bx, by, -E / 2)} C${p(m2x, m2y, -co)} ${p(m1x, m1y, -co)} ${p(ax, ay, -E / 2)} Z`
    );
  }

  // One layer per island, behind its body: the goo (a proxy of the pill,
  // the necks and the ears' proxies, in the pill's colour) and the ears.
  function layerOf(island) {
    if (layers.has(island)) return layers.get(island);
    const id = 'i-ear-goo-' + ++seq;
    const svg = document.createElementNS(SVGNS, 'svg');
    svg.setAttribute('class', 'i-ear-goo');
    svg.setAttribute('aria-hidden', 'true');
    svg.innerHTML =
      `<defs><filter id="${id}" filterUnits="userSpaceOnUse" x="-400" y="-100" width="2400" height="400" color-interpolation-filters="sRGB">` +
      '<feGaussianBlur stdDeviation="4"/><feColorMatrix values="1 0 0 0 0  0 1 0 0 0  0 0 1 0 0  0 0 0 20 -9"/></filter></defs>' +
      `<g filter="url(#${id})"><rect/></g>`;
    const L = { layer: h('div', 'i-ear-layer', svg), goo: svg.querySelector('g'), pill: svg.querySelector('rect'), list: [] };
    L.job = (dt) => paint(island, L, dt);
    island.root.append(L.layer);
    layers.set(island, L);
    return L;
  }

  // The timeline: out with a soft overshoot, the neck thins from 60 ms,
  // the content from 100 ms, the hold counts from 520 ms (paused while
  // hovered or focused), then back behind the edge.
  function step(e, ms) {
    e.t += ms;
    if (e.phase === 'in') {
      if (e.t > EAR.tetherDelay) e.tether.set(0);
      if (e.t > EAR.inkDelay) e.ink.set(1);
      if (e.t > EAR.settle) e.phase = 'hold';
    } else if (e.phase === 'hold' && !e.hover) {
      e.held += ms;
      if (e.held >= EAR.hold) leave(e);
    }
    for (const sp of [e.o, e.s, e.ink, e.tether]) sp.step(ms / 1000);
  }

  function leave(e) {
    if (e.phase === 'out') return;
    e.phase = 'out';
    e.outAt = e.t;
    e.el.classList.remove('is-in');
    if (e.still) return;
    e.o.response = 0.38;
    e.o.damping = 0.86;
    e.o.set(e.hidden);
    e.tether.set(1);
    e.ink.response = 0.15;
    e.ink.set(0);
    e.s.set(0.85);
  }

  const gone = (e) => e.phase === 'out' && (e.still ? e.t - e.outAt > EAR.fade : e.o.value <= e.hidden + 3);

  // Removes an ear; `gulp`: the island swallows it with a 2 to 3 px swell.
  function drop(island, L, e, gulp) {
    const i = L.list.indexOf(e);
    if (i < 0) return;
    L.list.splice(i, 1);
    e.el.remove();
    e.proxy.remove();
    e.neck.remove();
    if (gulp && i === 0 && !e.still) {
      island.w.velocity += EAR.gulp;
      island.w.moving = true;
      Ticker.add(island.job);
    }
    if (e.d.onGone) e.d.onGone();
  }

  // Each ear hangs 8 px right of the island, or of the ear before it.
  function paint(island, L, dt) {
    let A = { l: SHOULDER, r: SHOULDER + island.w.value, t: 0, b: island.h.value };
    setRect(L.pill, A.l + 1, -40, A.r - A.l - 2, A.b + 39, Math.min(island.r.value, A.b / 2));
    for (const e of L.list.slice()) {
      step(e, dt * 1000);
      if (gone(e)) {
        drop(island, L, e, true);
        continue;
      }
      const x = A.r + EAR.gap + e.o.value, sc = e.s.value, vw = e.w * sc;
      e.el.style.transform = `translate(${x.toFixed(2)}px, 0) scale(${sc.toFixed(4)})`;
      e.body.style.setProperty('--ear-ink', clamp(e.ink.value, 0, 1).toFixed(3));
      setRect(e.proxy, x, -40, vw, 32 * sc + 40, 16 * sc);
      const d = e.still ? '' : neckPath(A, { l: x, r: x + vw, t: 0, b: 32 * sc }, EAR.neck * clamp(e.tether.value, 0, 1));
      if (d) e.neck.setAttribute('d', d);
      else e.neck.removeAttribute('d');
      e.el.style.pointerEvents = e.phase === 'out' ? 'none' : 'auto';
      A = { l: x, r: x + vw, t: 0, b: 32 };
    }
    L.layer.classList.toggle('is-active', L.list.length > 0);
    return L.list.length > 0;
  }

  function earElement(d) {
    const pic = d.app ? appIcon(d.app, 18) : glyph(d.icon || 'bell', 'i-accent');
    const body = h('div', 'i-ear-body', h('span', 'i-ear-ink', [pic, h('b', 'i-ear-who', d.who || '')]));
    const el = h('div', 'i-ear', [h('span', 'i-ear-nub'), body, h('span', 'isla-shoulder isla-shoulder-r')]);
    el.tabIndex = 0;
    el.setAttribute('role', 'button');
    el.setAttribute('aria-label', d.label || 'Open ' + (d.who || 'the arrival'));
    return { el, body };
  }

  // Isla.ear(island, d): d = { app, icon, who, label, onOpen(), onGone() }.
  // A click or Enter opens it (d.onOpen) and removes it at once. Returns
  // { leave() } to send it back early.
  function ear(island, d) {
    const L = layerOf(island);
    const { el, body } = earElement(d);
    const still = reduced();
    L.layer.append(el);
    L.layer.classList.add('is-active');
    const proxy = document.createElementNS(SVGNS, 'rect');
    const neck = document.createElementNS(SVGNS, 'path');
    L.goo.append(neck, proxy);
    const w = Math.ceil(body.offsetWidth);
    const hidden = still ? 0 : -(w + EAR.gap + 4);
    const e = {
      d, el, body, proxy, neck, w, hidden, still, phase: 'in', t: 0, held: 0, hover: false,
      o: new Spring(hidden, 0.42, 0.66, 0.05),
      s: new Spring(still ? 1 : 0.8, 0.34, 0.68, 0.002),
      ink: new Spring(still ? 1 : 0, 0.3, 0.9, 0.002),
      tether: new Spring(still ? 0 : 1, 0.5, 1, 0.002),
    };
    e.o.set(0);
    e.s.set(1);
    el.classList.toggle('is-still', still);
    requestAnimationFrame(() => el.classList.add('is-in'));
    const hold = (on) => () => (e.hover = on);
    if (still) proxy.style.display = 'none';
    el.addEventListener('pointerenter', hold(true));
    el.addEventListener('pointerleave', hold(false));
    el.addEventListener('focus', hold(true));
    el.addEventListener('blur', hold(false));
    const open = () => {
      drop(island, L, e, false);
      if (d.onOpen) d.onOpen();
    };
    el.addEventListener('click', (ev) => (ev.stopPropagation(), open()));
    el.addEventListener('keydown', (ev) => {
      if (ev.key !== 'Enter' && ev.key !== ' ') return;
      ev.preventDefault();
      open();
    });
    L.list.push(e);
    L.job(0);
    Ticker.add(L.job);
    return { leave: () => leave(e) };
  }

  window.Isla.ear = ear;
})();
