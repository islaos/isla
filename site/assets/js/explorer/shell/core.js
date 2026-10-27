// The explorer's core: where demos register, the context each one plays with, and playing, stopping and resting the desk.
(function () {
  'use strict';

  const { h, reduced } = window.Isla;
  const S = window.IslaSite;
  const desk = S.desk;
  const F = window.IslaFeatures;

  // `views` are tier A (really interactive), `scripts` tier B (a scripted
  // preview). A view may carry `watch` steps: its reel in the tour, and what
  // a phone plays when `phone` is 'watch' (the view needs a mouse).
  const X = {
    views: {},
    scripts: {},
    view(id, make, opts) {
      this.views[id] = Object.assign({ make, phone: 'tap', watch: null }, opts || {});
    },
    script(id, steps) {
      this.scripts[id] = steps;
    },
    desk,
    feature: (id) => F.byId(id),
    current: null,
  };

  // What a feature is here: 'try', 'watch', or null (its map row only). The
  // tiers come from demos.js; an entry with nothing registered drops to null.
  X.tierOf = (id) => {
    if (X.TIERS.try.includes(id) && X.views[id]) return 'try';
    if (X.TIERS.watch.includes(id) && X.scripts[id]) return 'watch';
    return null;
  };

  // The steps a phone or the tour plays for `id`, or null when it plays live.
  X.stepsFor = (id, forTour) => {
    const tier = X.tierOf(id);
    if (tier === 'watch') return X.scripts[id];
    if (tier === 'try' && (forTour || (desk.phone && X.views[id].phone === 'watch'))) return X.views[id].watch;
    return null;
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
    windows: () => Array.from(desk.el.querySelectorAll('.ex-win')),
  };

  // What a play starts and its end undoes: timers, listeners, overlay
  // layers, desk attributes and `onEnd` hooks.
  function lifetime(ctx) {
    const timers = new Set();
    const ends = [];
    const attrs = new Set();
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
      // A desk attribute (`mode`, `warm`, `wall`, ...) that the play's end clears.
      set(name, value) {
        attrs.add(name);
        if (value === null || value === undefined || value === false) delete desk.el.dataset[name];
        else desk.el.dataset[name] = value;
      },
      end() {
        ctx.live = false;
        timers.forEach((t) => clearTimeout(t));
        ends.forEach((fn) => fn());
        attrs.forEach((name) => delete desk.el.dataset[name]);
      },
    };
  }

  // The context one play gets.
  function makeCtx(feature, detail) {
    const ctx = {
      feature,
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
      play: (id, more) => X.play(id, more),
    };
    return Object.assign(ctx, geometry, lifetime(ctx));
  }

  // Stops what plays: its context ends, the island goes back to the clock.
  X.stop = () => {
    const cur = X.current;
    if (!cur) return;
    X.current = null;
    if (cur.handle && cur.handle.stop) cur.handle.stop();
    cur.ctx.end();
    if (desk.el.contains(document.activeElement)) document.activeElement.blur();
    desk.island.show('compact');
  };

  X.rest = () => {
    X.stop();
    X.caption.rest();
    X.root.dataset.view = 'idle';
  };

  // Plays a feature: a tier A view live, or its steps (tier B, a phone's
  // stand-in, the tour's reel); a feature with neither only shows its caption.
  X.play = (id, detail) => {
    const feature = F.byId(id);
    if (!feature) return;
    X.stop();
    X.phone.hide();
    desk.dismissCoach();
    const ctx = makeCtx(feature, detail);
    const steps = X.stepsFor(id, detail && detail.tour);
    const tier = X.tierOf(id);
    X.current = { id, ctx, handle: null, tier: steps ? 'watch' : tier };
    X.root.dataset.view = X.current.tier || 'row';
    X.caption.show(feature, X.current.tier, detail);
    if (steps) X.current.handle = X.runner.run(ctx, steps, detail);
    else if (tier === 'try') X.current.handle = X.views[id].make(ctx) || null;
  };

  // Esc: a view that handled it calls preventDefault; otherwise the play ends.
  X.escape = () => {
    if (!X.current) return false;
    if (X.current.handle && X.current.handle.escape && X.current.handle.escape()) return true;
    X.rest();
    return true;
  };

  X.root = desk.root;
  window.IslaExplorer = X;
})();
