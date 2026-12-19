// The island: Isla's black pill, drawn in the page. One body clipped by a clip-path inset and two
// shoulders, moved by the shell's own springs (SwiftUI style response and damping fraction, as in
// Spring.qml), solved at 240 Hz. Its views live in views.js.
// Adds the engine to window.Respiro for page.js and waitlist.js.
(function () {
  'use strict';

  const $ = (s, r = document) => r.querySelector(s);
  const $$ = (s, r = document) => [...r.querySelectorAll(s)];
  const { STATES, SH, MAXW, MAXH } = window.Respiro;
  const RM = window.matchMedia('(prefers-reduced-motion: reduce)');

  // framebudget's decision (assets/js/budget/budget.js): an effect is allowed until the boot script says otherwise.
  function allows(effect) {
    const fx = document.documentElement.dataset.framebudgetEffects;
    return fx === undefined || fx.split(/\s+/).includes(effect);
  }
  const still = () => RM.matches || !allows('entrances');



  // Spring constants from response (s) and damping fraction: growing opens a touch bouncy, tucking settles flat.
  const SPR = { grow: { w: [0.44, 0.74], h: [0.5, 0.72] }, tuck: { w: [0.38, 0.86], h: [0.4, 0.88] }, r: [0.42, 0.9] };
  const kc = ([resp, damp]) => ({ k: ((2 * Math.PI) / resp) ** 2, c: (4 * Math.PI * damp) / resp });

  // One frame of the springs, solved in 1/240 s steps; false once every axis has settled.
  function integrate(isl, now) {
    let dt = Math.min(0.064, (now - isl.last) / 1000);
    isl.last = now;
    const h = 1 / 240;
    while (dt > 1e-6) {
      const st = Math.min(h, dt);
      dt -= st;
      for (const a of ['w', 'h', 'r']) {
        const { k, c } = isl.p[a];
        const acc = -k * (isl.x[a] - isl.t[a]) - c * isl.v[a];
        isl.v[a] += acc * st;
        isl.x[a] += isl.v[a] * st;
      }
    }
    const moving = ['w', 'h', 'r'].some((a) => Math.abs(isl.x[a] - isl.t[a]) > 0.05 || Math.abs(isl.v[a]) > 0.05);
    if (!moving) {
      isl.x = { ...isl.t };
      isl.v = { w: 0, h: 0, r: 0 };
    }
    return moving;
  }

  // The body's clip and the shoulders' positions for the current size.
  function paint(isl) {
    const w = Math.max(0, Math.min(MAXW, isl.x.w));
    const h = Math.max(0, Math.min(MAXH, isl.x.h));
    const r = Math.max(0, Math.min(isl.x.r, h / 2, w / 2));
    const side = (MAXW - w) / 2;
    isl.body.style.clipPath = `inset(0 ${side.toFixed(2)}px ${(MAXH - h).toFixed(2)}px ${side.toFixed(2)}px round 0 0 ${r.toFixed(2)}px ${r.toFixed(2)}px)`;
    const s = Math.min(SH, h) / SH;
    isl.shL.style.transform = `translateX(${side.toFixed(2)}px) scale(${s.toFixed(3)})`;
    isl.shR.style.transform = `translateX(${(SH + MAXW - side).toFixed(2)}px) scale(${s.toFixed(3)})`;
  }

  // The pill's frame and one layer per state, laid out once; set() shows the layer it needs.
  function markup() {
    const W = MAXW + 2 * SH;
    const views = Object.entries(STATES)
      .filter(([, s]) => s.html)
      .map(([id, s]) => `<div class="isl-c" data-s="${id}" style="left:${SH + (MAXW - s.w) / 2}px;width:${s.w}px;height:${s.h}px">${s.html}</div>`)
      .join('');
    return `<div class="isl-in" style="width:${W}px;height:${MAXH}px"><div class="isl-shape"><i class="isl-sh l"></i><i class="isl-sh r"></i><div class="isl-body" style="left:${SH}px;width:${MAXW}px;height:${MAXH}px"></div></div>${views}</div>`;
  }

  // The signature open: edge, drop, island, inhale, exhale.
  function breathe(isl, end) {
    isl.clear();
    if (still()) {
      isl.set(end, true);
      return;
    }
    isl.set('edge', true);
    isl.later(120, () => isl.set('drop'));
    isl.later(420, () => isl.set('rest'));
    isl.later(1400, () => isl.set('music'));
    isl.opening = true;
    isl.later(2150, () => {
      isl.opening = false;
      isl.set(end);
    });
  }

  class Island {
    constructor(host) {
      this.host = host;
      this.clock = null;
      this.fixedClock = false;
      this.busy = false;
      this.opening = false;
      host.innerHTML = markup();
      this.inner = $('.isl-in', host);
      this.body = $('.isl-body', host);
      this.shL = $('.isl-sh.l', host);
      this.shR = $('.isl-sh.r', host);
      this.x = { w: 24, h: 0, r: 0 };
      this.v = { w: 0, h: 0, r: 0 };
      this.t = { ...this.x };
      this.p = {};
      this.state = 'edge';
      this.timers = [];
      this.raf = 0;
      this.last = 0;
      this.apply();
      this.scale(1);
    }
    scale(ps) {
      this.inner.style.transform = `translateX(-50%) scale(${ps})`;
    }
    set(id, instant) {
      const s = STATES[id];
      if (!s) return;
      this.state = id;
      const grow = s.w * s.h >= this.t.w * this.t.h;
      this.p = { w: kc(grow ? SPR.grow.w : SPR.tuck.w), h: kc(grow ? SPR.grow.h : SPR.tuck.h), r: kc(SPR.r) };
      this.t = { w: s.w, h: s.h, r: s.r };
      $$('.isl-c', this.host).forEach((c) => c.classList.toggle('on', c.dataset.s === id));
      if (instant || still()) {
        this.x = { ...this.t };
        this.v = { w: 0, h: 0, r: 0 };
        this.apply();
        return;
      }
      if (!this.raf) {
        this.last = performance.now();
        this.raf = requestAnimationFrame((t) => this.tick(t));
      }
    }
    tick(now) {
      const moving = integrate(this, now);
      paint(this);
      this.raf = moving ? requestAnimationFrame((t) => this.tick(t)) : 0;
    }
    apply() {
      paint(this);
    }
    setClock(str) {
      this.clock = str;
      $$('.clk', this.host).forEach((e) => (e.textContent = str));
    }
    clear() {
      this.timers.forEach(clearTimeout);
      this.timers = [];
      this.opening = false;
    }
    later(ms, fn) {
      this.timers.push(setTimeout(fn, ms));
    }
    respiro(end = 'restmusic') {
      breathe(this, end);
    }
  }

  // Depth lines around a hanging pill, like a chart's bathymetry.
  function outline(cx, w, h, r, s) {
    const x0 = cx - w / 2;
    const x1 = cx + w / 2;
    r = Math.min(r, h, w / 2);
    s = Math.max(0, Math.min(s, h - r));
    return `M${x0 - s} 0A${s} ${s} 0 0 1 ${x0} ${s}V${h - r}A${r} ${r} 0 0 0 ${x0 + r} ${h}H${x1 - r}A${r} ${r} 0 0 0 ${x1} ${h - r}V${s}A${s} ${s} 0 0 1 ${x1 + s} 0`;
  }
  function contours(svg, { w, h, r, ps, n = 14, gap = 22, grow = 1.18 }) {
    if (!svg) return;
    const W = Math.min(2400, (w + 2 * n * gap * grow + 400) * ps);
    const H = (h + n * gap * grow + 40) * ps;
    const cx = W / 2;
    svg.setAttribute('width', W);
    svg.setAttribute('height', H);
    svg.setAttribute('viewBox', `0 0 ${W} ${H}`);
    let out = '';
    for (let i = 1; i <= n; i++) {
      const o = (i * gap + i * i * 0.9) * ps;
      out += `<path d="${outline(cx, w * ps + 2 * o, h * ps + o, r * ps + o * 0.6, SH * ps + o * 0.5)}" style="opacity:${(1 - i / (n + 1)).toFixed(3)}"/>`;
    }
    svg.innerHTML = out;
  }

  Object.assign(window.Respiro, { $, $$, RM, allows, still, kc, Island, contours });
})();
