// The explorer's core: the live desk's state and events, and the surfaces (launcher, Capture, an app...) the visitor opens on it, one at a time.
(function () {
  'use strict';

  const { h, reduced } = window.Isla;
  const desk = window.IslaSite.desk;
  const F = window.IslaFeatures;

  // A surface is what grows over the resting desk: `make(ctx)` builds it and
  // may return { escape(), stop() }. `info` captions a surface that is not a
  // feature of its own (an app): { name, line, keys }.
  const X = {
    desk,
    root: desk.root,
    island: desk.island,
    surfaces: {},
    current: null,
    view(id, make, info) {
      this.surfaces[id] = { make, info: info || null };
    },
  };

  // The desk's state: what the Control center, Appearance and the session
  // change, read by every part of the desk. `X.on('state', fn)` hears it.
  X.state = { dark: true, warm: false, dnd: false, game: false, profile: 'balanced', awake: false, vpn: false, wifi: true, bluetooth: true, held: false, locked: false, inuse: false, demo: false, ws: 1, volume: 62, brightness: 74 };
  const handlers = {};
  // `X.on` returns the function that stops listening.
  X.emit = (type, detail) => (handlers[type] || []).slice().forEach((fn) => fn(detail));
  X.on = (type, fn) => {
    const list = (handlers[type] = handlers[type] || []);
    list.push(fn);
    return () => list.splice(list.indexOf(fn), 1);
  };
  X.set = (key, value) => {
    if (X.state[key] === value) return;
    X.state[key] = value;
    X.emit('state', { key, value });
  };

  // Desk geometry: pointer and element positions in the desk's own pixels.
  const geometry = {
    point(e) {
      const r = desk.el.getBoundingClientRect();
      return { x: (e.clientX - r.left) / desk.k, y: (e.clientY - r.top) / desk.k };
    },
    rect(el) {
      const r = desk.el.getBoundingClientRect();
      const b = el.getBoundingClientRect();
      return { x: (b.left - r.left) / desk.k, y: (b.top - r.top) / desk.k, w: b.width / desk.k, h: b.height / desk.k };
    },
    windows: () => Array.from(desk.el.querySelectorAll('.ex-win:not([hidden])')),
  };

  // What a surface starts and its end undoes: timers, listeners, overlay
  // layers and `onEnd` hooks.
  function lifetime(ctx) {
    const timers = new Set();
    const ends = [];
    return {
      later(fn, ms) {
        const t = setTimeout(() => {
          timers.delete(t);
          if (ctx.live) fn();
        }, ms);
        timers.add(t);
        return t;
      },
      every(fn, ms) {
        const t = setInterval(() => ctx.live && fn(), ms);
        timers.add(t);
        return t;
      },
      cancel(t) {
        clearTimeout(t);
        clearInterval(t);
        timers.delete(t);
      },
      on(target, type, fn, opts) {
        target.addEventListener(type, fn, opts);
        ends.push(() => target.removeEventListener(type, fn, opts));
      },
      onEnd: (fn) => ends.push(fn),
      // A box over the whole desk, under the island, or over it with `over`.
      layer(cls, over) {
        const el = h('div', 'ex-overlay' + (cls ? ' ' + cls : ''));
        (over ? desk.over : desk.under).append(el);
        ends.push(() => el.remove());
        return el;
      },
      end() {
        ctx.live = false;
        timers.forEach((t) => clearTimeout(t) || clearInterval(t));
        ends.forEach((fn) => fn());
      },
    };
  }

  function makeCtx(id, detail) {
    const ctx = {
      id,
      detail: detail || {},
      desk: desk.el,
      island: desk.island,
      W: desk.W,
      H: desk.H,
      phone: desk.phone,
      live: true,
      reduced,
      say: (text) => X.caption.say(text),
      rest: () => X.rest(),
      open: (more, d) => X.open(more, d),
    };
    return Object.assign(ctx, geometry, lifetime(ctx));
  }

  // Defines `name` (or reuses it when `data` is null), shows it, and shrinks
  // the island when the state is larger than the desk; the end restores it.
  // The interface size (Super+Alt+= and -) scales the island; a state
  // larger than the desk shrinks to fit it.
  X.uiScale = 1;
  X.grow = (ctx, name, data) => {
    const isl = ctx.island;
    const v = data ? isl.define(name, data) : isl.views[name];
    isl.show(name);
    const k = Math.min(X.uiScale, (ctx.W - 16) / v.width, (ctx.H - 12) / (v.height || 1));
    if (!ctx.scaled) ctx.onEnd(() => isl.setScale(X.uiScale));
    isl.setScale((ctx.scaled = k));
    return v;
  };

  // Ends the surface on screen; the island goes back to the resting deck.
  X.stop = () => {
    const cur = X.current;
    if (!cur) return;
    X.current = null;
    if (cur.handle && cur.handle.stop) cur.handle.stop();
    cur.ctx.end();
    if (desk.el.contains(document.activeElement) && document.activeElement !== desk.screen) desk.screen.focus({ preventScroll: true });
    X.pill.rest();
    X.emit('surface', null);
  };

  X.rest = () => {
    X.stop();
    X.caption.rest();
  };

  // Opens surface `id` live. Its caption is the feature's own (or the
  // surface's info); `detail.keep` keeps the caption a feature pick wrote.
  X.open = (id, detail) => {
    const s = X.surfaces[id];
    if (!s) return false;
    X.stop();
    desk.dismissCoach();
    X.pill.closeAll();
    const ctx = makeCtx(id, detail);
    X.current = { id, ctx, handle: null };
    if (!(detail && detail.keep)) X.caption.show(F.byId(id) || s.info || { name: id });
    X.current.handle = s.make(ctx) || null;
    X.emit('surface', id);
    return true;
  };
  X.isOpen = (id) => !!X.current && X.current.id === id;
  X.toggle = (id, detail) => (X.isOpen(id) ? X.rest() : X.open(id, detail));

  // Esc: a surface that handled it returns true; otherwise it closes.
  X.escape = () => {
    if (!X.current) return false;
    if (X.current.handle && X.current.handle.escape && X.current.handle.escape()) return true;
    X.rest();
    return true;
  };

  window.IslaExplorer = X;
})();
