// Live bubbles beside the pill: pulled out of a glance on a gooey neck, parked right then left, merged back by dragging (gestures SPEC 2.3, 4.3).
(function () {
  'use strict';

  const { Spring, Ticker, Glances, h } = window.Isla;
  const DP = window.IslaParts.deck;
  const { clamp, lerp } = DP;
  const SVGNS = 'http://www.w3.org/2000/svg';

  const B = { gap: 8, pinAt: 36, neck: 18, mergeGap: 3, edge: 12 };
  const SIDE = { r: 'on the right', l: 'on the left' };
  const SPRINGS = ['x', 'y', 's', 'vis', 'ink', 'tether', 'bw', 'bh', 'br'];
  let gooSeq = 0;

  function setRect(el, x, y, w, hh, r) {
    el.setAttribute('x', x.toFixed(2));
    el.setAttribute('y', y.toFixed(2));
    el.setAttribute('width', Math.max(0, w).toFixed(2));
    el.setAttribute('height', Math.max(0, hh).toFixed(2));
    el.setAttribute('rx', Math.max(0, r).toFixed(2));
  }

  // The neck: an hourglass from the pill to the bubble, its waist thinner
  // than its ends; under the goo filter the ends become fillets, and below
  // about 5 px the waist breaks.
  function neckPath(A, Bx, t) {
    const inset = 8;
    const ax = clamp((Bx.l + Bx.r) / 2, A.l + inset, A.r - inset), ay = clamp((Bx.t + Bx.b) / 2, A.t + inset, A.b - inset);
    const bx = clamp(ax, Bx.l + inset, Bx.r - inset), by = clamp(ay, Bx.t + inset, Bx.b - inset);
    const dx = bx - ax, dy = by - ay, len = Math.hypot(dx, dy);
    if (len < 1 || t < 1) return '';
    const nx = -dy / len, ny = dx / len, E = t * 1.5, co = (4 * t * 0.62 - E) / 6;
    const p = (x, y, k) => `${(x + nx * k).toFixed(2)} ${(y + ny * k).toFixed(2)}`;
    const m1x = lerp(ax, bx, 1 / 3), m1y = lerp(ay, by, 1 / 3), m2x = lerp(ax, bx, 2 / 3), m2y = lerp(ay, by, 2 / 3);
    return `M${p(ax, ay, E / 2)} C${p(m1x, m1y, co)} ${p(m2x, m2y, co)} ${p(bx, by, E / 2)} L${p(bx, by, -E / 2)} C${p(m2x, m2y, -co)} ${p(m1x, m1y, -co)} ${p(ax, ay, -E / 2)} Z`;
  }

  const gapOf = (A, Bx) => Math.hypot(Math.max(A.l - Bx.r, Bx.l - A.r, 0), Math.max(A.t - Bx.b, Bx.t - A.b, 0));

  class Bubbles {
    constructor(deck) {
      this.deck = deck;
      this.island = deck.island;
      this.list = [];
      this.card = null;
      const fid = 'dk-goo-' + ++gooSeq;
      this.svg = document.createElementNS(SVGNS, 'svg');
      this.svg.setAttribute('class', 'dk-goo');
      this.svg.setAttribute('viewBox', '-1000 -100 2000 800');
      this.svg.innerHTML =
        `<defs><filter id="${fid}" filterUnits="userSpaceOnUse" x="-1000" y="-100" width="2000" height="800" color-interpolation-filters="sRGB">` +
        '<feGaussianBlur stdDeviation="4"/><feColorMatrix values="1 0 0 0 0  0 1 0 0 0  0 0 1 0 0  0 0 0 20 -9"/></filter></defs>' +
        `<g filter="url(#${fid})"><rect/></g>`;
      this.goo = this.svg.querySelector('g');
      this.pillProxy = this.goo.firstChild;
      this.gooLayer = h('div', 'dk-goo-layer', this.svg);
      this.layer = h('div', 'dk-blayer');
      this.island.host.prepend(this.gooLayer);
      this.island.host.append(this.layer);
      this.job = (dt) => this.frame(dt);
    }

    // --------------------------------------------------------- queries

    isOpen() {
      return this.island.current !== 'deck';
    }
    live() {
      return this.list.filter((b) => b.mode !== 'merge' && b.mode !== 'retract');
    }
    find(kind) {
      return this.live().find((b) => b.kind === kind);
    }
    kinds() {
      return this.live().map((b) => b.kind);
    }
    freeSide() {
      return this.live().some((b) => b.side === 'r') ? 'l' : 'r';
    }
    canBubble(kind) {
      const g = Glances[kind];
      return !!g && kind !== 'home' && !!g.mini(this.deck.data);
    }
    refuse(kind) {
      const g = Glances[kind];
      if (!this.canBubble(kind)) return (g ? g.label : kind) + ' stays on the island';
      if (this.find(kind)) return g.label + ' is already a bubble';
      const max = this.deck.opts.maxBubbles();
      if (this.live().length >= max) return max > 1 ? 'Two bubbles at most: return one first' : 'One bubble at a time here: return it first';
      return null;
    }
    pillRect() {
      const w = this.island.w.value, hh = this.island.h.value;
      return { l: -w / 2, r: w / 2, t: 0, b: hh, w, h: hh, rad: Math.min(this.island.r.value, hh / 2, w / 2) };
    }
    // Half the room the stage gives, in island pixels.
    half() {
      const stage = this.island.host.closest('.stage') || this.island.host.parentElement;
      return stage.clientWidth / 2 / (this.island.s.value || 1);
    }
    slotX(b) {
      const pager = this.deck.pager;
      const w = this.isOpen() ? pager.shapeAt(pager.index).w : this.island.w.value;
      const half = this.half();
      if (b.side === 'r') return Math.max(-half + B.edge, Math.min(w / 2 + B.gap, half - B.edge - b.w));
      return Math.min(half - B.edge - b.w, Math.max(-w / 2 - B.gap - b.w, -half + B.edge));
    }

    // ----------------------------------------------------------- build

    make(kind, side) {
      const g = Glances[kind];
      const miniEl = g.mini(this.deck.data);
      const mini = h('div', 'dk-bub-mini', miniEl);
      const cardWrap = h('div', 'dk-bcard');
      const body = h('div', 'dk-bub-body is-' + side, [mini, cardWrap]);
      const shL = h('span', 'isla-shoulder isla-shoulder-l' + (side === 'r' ? ' dk-small' : ''));
      const shR = h('span', 'isla-shoulder isla-shoulder-r' + (side === 'l' ? ' dk-small' : ''));
      const el = h('div', 'dk-bub', [shL, body, shR]);
      el.tabIndex = 0;
      el.setAttribute('role', 'button');
      el.setAttribute('aria-label', g.label + ' bubble. Enter opens, Delete returns it to the island, Shift+F10 for quick actions');
      this.layer.append(el);
      const proxy = document.createElementNS(SVGNS, 'rect');
      const neck = document.createElementNS(SVGNS, 'path');
      this.goo.append(neck, proxy);
      const w0 = Math.ceil(mini.offsetWidth) || 48;
      const b = { kind, side, g, el, body, mini, miniEl, cardWrap, shL, shR, proxy, neck, w: w0, miniW: w0, mode: 'park' };
      b.x = new Spring(0, 0.42, 0.66, 0.05);
      b.y = new Spring(0, 0.4, 0.78, 0.05);
      b.s = new Spring(1, 0.34, 0.68, 0.002);
      b.vis = new Spring(1, 0.26, 0.92, 0.002);
      b.ink = new Spring(1, 0.3, 0.9, 0.002);
      b.tether = new Spring(0, 0.5, 1, 0.002);
      b.bw = new Spring(w0, 0.44, 0.74, 0.05);
      b.bh = new Spring(32, 0.5, 0.72, 0.05);
      b.br = new Spring(16, 0.42, 0.9, 0.05);
      DP.bindBubble(this.deck, b);
      this.list.push(b);
      return b;
    }

    snap(b, vals) {
      for (const [k, v] of Object.entries(vals)) Object.assign(b[k], { value: v, target: v, velocity: 0, moving: false });
    }

    remove(b) {
      const i = this.list.indexOf(b);
      if (i < 0) return;
      this.list.splice(i, 1);
      b.el.remove();
      b.proxy.remove();
      b.neck.remove();
      this.kick();
    }

    // Live content: a ticking timer, a moving lyric line.
    refresh(kind) {
      const b = this.find(kind);
      if (!b) return;
      const d = this.deck.data;
      if (b.miniEl.update && b.miniEl.update(d) && b.mode === 'park') this.remeasure(b);
      if (b.view && b.view.update) b.view.update(d);
    }

    remeasure(b) {
      b.miniW = Math.ceil(b.mini.offsetWidth) || b.miniW;
      if (b.mode !== 'park') return;
      b.bw.set(b.miniW);
      this.kick();
    }

    // ----------------------------------------------------------- paint

    paintBubble(b, P) {
      const vis = clamp(b.vis.value, 0, 1);
      b.w = b.bw.value;
      const bh = b.bh.value;
      const x = lerp(-b.w / 2, b.x.value, vis);
      const y = Math.max(0, b.y.value);
      const sc = Math.max(0.05, b.s.value * lerp(0.6, 1, vis));
      const tr = clamp(y * 1.6, 0, 16).toFixed(1);
      const br = Math.max(0, Math.min(b.br.value, bh / 2, b.w / 2)).toFixed(1);
      b.body.style.width = b.w.toFixed(2) + 'px';
      b.body.style.height = bh.toFixed(2) + 'px';
      b.body.style.borderRadius = `${tr}px ${tr}px ${br}px ${br}px`;
      b.body.style.setProperty('--shadow', (0.55 * clamp((bh - 32) / 40, 0, 1)).toFixed(3));
      b.shL.style.opacity = b.shR.style.opacity = clamp(1 - y / 3, 0, 1).toFixed(3);
      b.el.style.transform = `translate(${x.toFixed(2)}px, ${y.toFixed(2)}px) scale(${sc.toFixed(4)})`;
      b.el.style.opacity = clamp(vis * 1.5, 0, 1).toFixed(3);
      const touchable = vis > 0.5 && !['merge', 'retract', 'bud'].includes(b.mode);
      b.el.style.pointerEvents = touchable ? 'auto' : 'none';
      b.el.inert = !touchable;
      b.mini.style.setProperty('--bub-ink', clamp(b.ink.value, 0, 1).toFixed(3));
      const vw = b.w * sc, vh = bh * sc, vl = x + (b.w - vw) / 2;
      const top = y <= 1 ? -40 : y;
      setRect(b.proxy, vl, top, vw, y + vh - top, Math.min(br * sc, vw / 2));
      const t = vis > 0.5 ? B.neck * clamp(b.tether.value, 0, 1) : 0;
      const d = neckPath({ l: P.l, r: P.r, t: 0, b: P.h }, { l: vl, r: vl + vw, t: y, b: y + Math.min(vh, 32) }, t);
      if (d) b.neck.setAttribute('d', d);
      else b.neck.removeAttribute('d');
      return t > 0.5;
    }

    frame(dt) {
      const isl = this.island;
      let moving = isl.w.moving || isl.h.moving || isl.s.moving || this.deck.pager.pos.moving;
      const open = this.isOpen();
      const P = this.pillRect();
      const scale = `scale(${isl.s.value})`;
      this.layer.style.transform = this.gooLayer.style.transform = scale;
      setRect(this.pillProxy, P.l, -40, P.w, P.h + 40, P.rad);
      let necks = false;
      for (const b of this.list.slice()) {
        if (b.mode !== 'bud' && b.mode !== 'drag') b.vis.set(open ? 0 : 1);
        for (const k of SPRINGS) {
          b[k].step(dt);
          if (b[k].moving) moving = true;
        }
        b.w = b.bw.value;
        if (this.step(b)) continue;
        if (this.paintBubble(b, P)) necks = true;
      }
      this.svg.style.display = necks ? '' : 'none';
      const near = (side) => this.list.some((b) => b.side === side && b.mode !== 'bud' && b.mode !== 'drag' && b.vis.value > 0.9);
      isl.host.classList.toggle('dk-has-r', near('r'));
      isl.host.classList.toggle('dk-has-l', near('l'));
      return moving;
    }

    // Mode changes as springs land; true when the bubble was removed.
    step(b) {
      const parked = ['park', 'card', 'closing'].includes(b.mode);
      if (parked) b.x.value = b.x.target = this.slotX(b);
      if (b.mode === 'fly') this.land(b);
      if (b.mode === 'closing' && !b.bw.moving && !b.bh.moving) this.parkCard(b);
      const sunk = Math.abs(b.x.value - b.x.target) < 3 && b.s.value < 0.62;
      if (!sunk || (b.mode !== 'merge' && b.mode !== 'retract')) return false;
      this.remove(b);
      return true;
    }

    // A bubble flying to its slot parks once its springs rest.
    land(b) {
      b.x.set(this.slotX(b));
      if (!b.x.moving && !b.y.moving && !b.s.moving) b.mode = 'park';
    }

    kick() {
      Ticker.add(this.job);
    }
  }

  Object.assign(DP, { Bubbles, B, SIDE, gapOf });
})();
