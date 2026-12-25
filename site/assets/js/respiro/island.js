// The island: Isla's black pill, drawn in the page. One body clipped by a clip-path inset and two
// shoulders, moved by the shell's own springs (SwiftUI style response and damping fraction, as in
// Spring.qml), solved at 240 Hz. Its views live in views.js, its springs in spring.js.
// Adds the engine to window.Respiro for page.js
// and the demos in assets/js/demos/.
(function () {
  'use strict';

  const $ = (s, r = document) => r.querySelector(s);
  const $$ = (s, r = document) => [...r.querySelectorAll(s)];
  const { STATES, SH, MAXW, MAXH, SPR, kc, integrate, paint } = window.Respiro;
  const { reduced: RM, still } = window.Motion;

  // The landing's scripts ask through window.Respiro.
  function allows(effect) {
    return window.Motion.allows(effect);
  }

  // The pill's frame and one layer per state, laid out once; set() shows the layer it needs.
  function markup(states) {
    const W = MAXW + 2 * SH;
    const views = Object.entries(states)
      .filter(([, s]) => s.html)
      .map(
        ([id, s]) =>
          `<div class="isl-c" data-s="${id}" style="left:${SH + (MAXW - s.w) / 2}px;width:${s.w}px;height:${s.h}px">${s.html}</div>`,
      )
      .join('');
    return `<div class="isl-in" style="width:${W}px;height:${MAXH}px"><div class="isl-shape"><i class="isl-sh l"></i><i class="isl-sh r"></i><div class="isl-body" style="left:${SH}px;width:${MAXW}px;height:${MAXH}px"></div></div>${views}</div>`;
  }

  // The signature open: edge, drop, island, exhale. Short, and never wider than where it ends, so it
  // covers nothing the resting pill would not.
  function breathe(isl, end) {
    isl.clear();
    if (still()) {
      isl.set(end, true);
      return;
    }
    isl.set('edge', true);
    isl.later(80, () => isl.set('drop'));
    isl.later(240, () => isl.set('rest'));
    isl.later(560, () => isl.set(end));
  }

  class Island {
    constructor(host, states = STATES) {
      this.states = states;
      this.host = host;
      this.clock = null;
      this.busy = false;
      host.innerHTML = markup(states);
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
    }
    later(ms, fn) {
      this.timers.push(setTimeout(fn, ms));
    }
    respiro(end = 'restmusic') {
      breathe(this, end);
    }
  }

  // Outside the class: lizard (the quality gate) misreads a method named `set`.
  Island.prototype.set = function set(id, instant) {
    const s = this.states[id];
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
  };

  Object.assign(window.Respiro, { $, $$, RM, allows, still, Island });
})();
