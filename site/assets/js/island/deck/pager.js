// The deck's pager: glances side by side in one pill view, moved by a spring, the pill size blended between neighbours (gestures SPEC 2.1, 4.1, 6).
(function () {
  'use strict';

  const { Spring, Ticker, Views, h, rv, reduced, allows } = window.Isla;

  // The gesture numbers of the shell (pill-gesture.js) and the mock.
  const T = {
    slop: 6,
    axisBias: 1.1,
    dragDistance: 110,
    travel: 0.6,
    flick: 0.18,
    velocityCap: 12,
    wheelLock: 140,
    wheelSettle: 150,
    notch: 50,
    longPress: 450,
    detach: 36,
    pushClose: 30,
    dotsLinger: 1300,
    fade: 300,
    fadeReduced: 140,
    idle: 8000,
  };
  const clamp = (v, a, b) => Math.max(a, Math.min(b, v));
  const lerp = (a, b, t) => a + (b - a) * t;
  // Past the first or last glance a drag still moves, ever more stiffly.
  const rubber = (over) => Math.sign(over) * (1 - 1 / (1 + Math.abs(over) * 0.9)) * 0.32;
  const banded = (raw, n) => (raw < 0 ? rubber(raw) : raw > n - 1 ? n - 1 + rubber(raw - (n - 1)) : raw);

  // A page at signed distance d from the settled glance: slides, shrinks a
  // little, blurs (with the blur budget) and fades. Reduced motion: a fade in place only.
  function layout(d, travel) {
    const ad = Math.abs(d);
    if (reduced()) return { x: 0, opacity: clamp(1 - 2 * ad, 0, 1), blur: 0, scale: 1 };
    const blur = allows('blur') ? clamp((ad - 0.2) * 7, 0, 6) : 0;
    return { x: d * travel, opacity: clamp(1 - ad, 0, 1), blur, scale: 1 - Math.min(ad, 1) * 0.1 };
  }

  // A row's size: a number, 'fit' (its first child plus `pad`), or its
  // intrinsic width; 32 tall and radius 16 unless it says otherwise.
  function measurePage(p) {
    const v = p.view;
    v.el.style.width = '';
    let w;
    if (typeof v.w === 'number') w = v.w;
    else if (v.w === 'fit') w = Math.ceil(v.el.firstElementChild.scrollWidth) + (v.pad || 0);
    else w = Math.ceil(v.el.offsetWidth);
    p.w = Math.max(v.minW || 0, w) || p.w || 120;
    p.h = v.h || 32;
    p.r = v.radius === undefined ? Math.min(16, p.h / 2) : v.radius;
    v.el.style.width = p.w + 'px';
    v.el.style.height = p.h + 'px';
  }

  // The pill view that holds the track of pages.
  Views.deck_track = (d) => ({
    el: h('div', 'i-view-inner dk-pager', rv(h('div', 'dk-reveal', d.track), 100, '0.94')),
    w: 200,
    h: 32,
    radius: 16,
  });

  class Pager {
    constructor(island, onSettle) {
      this.island = island;
      this.onSettle = onSettle;
      this.onPaint = null;
      this.pages = [];
      this.index = 0;
      this.pos = new Spring(0, 0.36, 0.8, 0.0005);
      this.track = h('div', 'dk-track');
      this.view = island.define('deck', { view: 'deck_track', track: this.track });
      this.dots = h('div', 'dk-dots');
      this.dots.setAttribute('aria-hidden', 'true');
      island.root.append(this.dots);
      this.free = false;
      this.jumping = false;
      this.job = (dt) => {
        this.pos.step(dt);
        this.paint();
        if (!this.pos.moving && !this.jumping) this.settled();
        return this.pos.moving;
      };
    }

    get n() {
      return this.pages.length;
    }
    get current() {
      return this.pages[this.index];
    }
    // The glance the pager is heading to: a click or a menu while it still
    // slides acts on where it lands, not on the page it left.
    get aimed() {
      return this.pages[clamp(Math.round(this.pos.target), 0, this.n - 1)];
    }

    // Replaces the pages, keeping `keep` (else the page on screen) in place.
    setPages(pages, keep) {
      const cur = keep || this.current;
      this.pages = pages;
      this.track.replaceChildren(...pages.map((p) => p.page));
      this.dots.replaceChildren(...pages.map((p) => p.dot));
      this.index = Math.max(0, pages.indexOf(cur));
      this.place(this.index);
      pages.forEach(measurePage);
      this.paint();
    }

    place(p) {
      Object.assign(this.pos, { value: p, target: p, velocity: 0, moving: false });
    }

    // The pill at fractional position p: sizes blend between the two
    // pages either side; past the ends it widens a little (max +28).
    shapeAt(p) {
      const n = this.n;
      const q = clamp(p, 0, n - 1);
      const i0 = Math.floor(q), i1 = Math.min(i0 + 1, n - 1), f = q - i0;
      const a = this.pages[i0], b = this.pages[i1];
      const over = p < 0 ? -p : p > n - 1 ? p - (n - 1) : 0;
      return { w: lerp(a.w, b.w, f) + Math.min(28, over * 60), h: lerp(a.h, b.h, f), r: lerp(a.r, b.r, f) };
    }

    paint() {
      if (!this.n) return;
      const isl = this.island;
      const p = this.pos.value;
      const s = this.shapeAt(p);
      const shown = isl.current === 'deck';
      if (shown && !this.free && !this.jumping) {
        for (const [spring, v] of [[isl.w, s.w], [isl.h, s.h], [isl.r, s.r]]) Object.assign(spring, { value: v, target: v, velocity: 0, moving: false });
        isl.paint();
      }
      const w = shown ? isl.w.value : s.w, hh = shown ? isl.h.value : s.h;
      this.view.el.style.width = w + 'px';
      this.view.el.style.height = hh + 'px';
      this.pages.forEach((pg, i) => this.paintPage(pg, i - p, hh, s.w * T.travel, i));
      this.pages.forEach((pg, i) => {
        const k = 1 - Math.min(1, Math.abs(i - p));
        pg.dot.style.width = lerp(5, 16, k) + 'px';
        pg.dot.style.opacity = lerp(0.4, 1, k).toFixed(3);
      });
      if (this.onPaint) this.onPaint();
    }

    paintPage(pg, d, hh, travel, i) {
      const on = i === this.index;
      const L = this.jumping ? { x: 0, opacity: on ? 1 : 0, blur: 0, scale: 1 } : layout(d, travel);
      const el = pg.page;
      const hidden = L.opacity <= 0.001 && !this.jumping;
      el.style.visibility = hidden ? 'hidden' : 'visible';
      el.inert = Math.abs(d) > 0.5;
      if (hidden) return;
      const y = (hh - pg.h) / 2;
      el.style.transform = `translate(calc(-50% + ${L.x.toFixed(2)}px), ${y.toFixed(2)}px) scale(${L.scale.toFixed(4)})`;
      el.style.opacity = L.opacity.toFixed(3);
      el.style.filter = L.blur > 0.05 ? `blur(${L.blur.toFixed(2)}px)` : 'none';
      el.style.zIndex = String(100 - Math.round(Math.abs(d) * 10));
    }

    // Moves under a finger or a touchpad: the raw position, rubber banded.
    drag(raw) {
      this.free = false;
      this.place(banded(raw, this.n));
      this.paint();
      this.touch();
    }

    go(i, velocity) {
      i = clamp(i, 0, this.n - 1);
      if (reduced() && Math.round(this.pos.value) !== i) return this.jump(i, T.fadeReduced);
      this.free = false;
      this.pos.target = i;
      if (velocity !== undefined) this.pos.velocity = velocity;
      this.pos.moving = true;
      this.touch();
      Ticker.add(this.job);
    }

    step(dir) {
      this.go(Math.round(this.pos.target) + dir);
    }

    // A far jump (idle return, a bubble leaving or merging, reduced
    // motion): no slide through the pages between; the content crossfades
    // while the pill springs to its size.
    jump(i, ms) {
      const isl = this.island;
      i = clamp(i, 0, this.n - 1);
      ms = ms || (reduced() ? T.fadeReduced : T.fade);
      this.place(i);
      this.index = i;
      this.jumping = isl.current === 'deck';
      this.track.style.setProperty('--fade', ms + 'ms');
      this.track.classList.add('is-fading');
      const s = this.shapeAt(i);
      if (this.jumping) {
        const growing = s.w > isl.w.value || s.h > isl.h.value;
        Object.assign(isl.w, { response: growing ? 0.44 : 0.38, damping: growing ? 0.74 : 0.86 });
        Object.assign(isl.h, { response: growing ? 0.5 : 0.4, damping: growing ? 0.72 : 0.88 });
        isl.w.set(s.w);
        isl.h.set(s.h);
        isl.r.set(s.r);
        Ticker.add(isl.job);
      }
      const t0 = performance.now();
      Ticker.add(() => {
        this.paint();
        if (isl.w.moving || isl.h.moving || performance.now() - t0 < ms) return true;
        this.jumping = false;
        this.track.classList.remove('is-fading');
        this.paint();
        this.settled(true);
        return false;
      });
    }

    // The pill springs back from a card on its own curves; the pager
    // follows its width until it settles, then drives it again.
    follow() {
      this.free = true;
      const isl = this.island;
      Ticker.add(() => {
        if (!this.free) return false;
        this.paint();
        if (isl.w.moving || isl.h.moving || isl.r.moving) return true;
        this.free = false;
        this.paint();
        return false;
      });
    }

    settled(force) {
      const i = clamp(Math.round(this.pos.value), 0, this.n - 1);
      if (i === this.index && !force) return;
      this.index = i;
      if (this.onSettle) this.onSettle(this.current);
    }

    // The dots hang under the pill while it moves, then fade.
    touch() {
      this.dots.classList.add('is-on');
      clearTimeout(this.dotTimer);
      this.dotTimer = setTimeout(() => this.dots.classList.remove('is-on'), T.dotsLinger);
    }
    hideDots() {
      clearTimeout(this.dotTimer);
      this.dots.classList.remove('is-on');
    }
  }

  window.IslaParts.deck = { T, clamp, lerp, banded, measurePage, Pager };
})();
