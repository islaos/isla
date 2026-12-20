// The island: Isla's black pill, drawn in the page. One body clipped by a clip-path inset and two
// shoulders, moved by the shell's own springs (SwiftUI style response and damping fraction, as in
// Spring.qml), solved at 240 Hz. Its views live in views.js, its springs in spring.js.
// Adds the engine to window.Respiro for page.js and waitlist.js.
(function () {
  'use strict';

  const $ = (s, r = document) => r.querySelector(s);
  const $$ = (s, r = document) => [...r.querySelectorAll(s)];
  const { STATES, SH, MAXW, MAXH, SPR, kc, integrate, paint } = window.Respiro;
  const RM = window.matchMedia('(prefers-reduced-motion: reduce)');

  // framebudget's decision (assets/js/budget/budget.js): an effect is allowed until the boot script says otherwise.
  function allows(effect) {
    const fx = document.documentElement.dataset.framebudgetEffects;
    return fx === undefined || fx.split(/\s+/).includes(effect);
  }
  const still = () => RM.matches || !allows('entrances');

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

  Object.assign(window.Respiro, { $, $$, RM, allows, still, Island });
})();
