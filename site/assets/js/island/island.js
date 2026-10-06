// The Island itself: one pill that holds every state and springs between their sizes.
(function () {
  'use strict';

  const { Spring, Ticker, Views, h } = window.Isla;

  // States that tuck back in rather than grow (`workspaces`: the workspace
  // pill flashing on a switch while the resting pill is the minimal one).
  const RESTING = ['compact', 'nav', 'minimal', 'workspaces'];

  // The widths of a compact view without and with its media slots
  // (CompactView.qml artSlot+waveSlot), measured with the slots snapped
  // open or shut, as they open on a transition.
  function compactWidths(view) {
    const el = view.el;
    const row = view.row;
    const had = row.classList.contains('has-media');
    el.classList.add('isla-still-slots');
    el.style.width = 'max-content';
    row.classList.remove('has-media');
    const base = Math.ceil(el.scrollWidth);
    row.classList.add('has-media');
    const media = Math.ceil(el.scrollWidth);
    row.classList.toggle('has-media', had);
    void el.offsetWidth;
    el.classList.remove('isla-still-slots');
    return { base, media };
  }

  class Island {
    constructor(host, opts) {
      // `fit(width)` returns the scale for a state of that width, so a narrow
      // screen shows the resting pill full size and shrinks only wide states.
      this.opts = Object.assign({ scale: 1, fit: null }, opts || {});
      this.host = host;
      this.root = h('div', 'isla');
      this.body = h('div', 'isla-body');
      this.root.append(h('span', 'isla-shoulder isla-shoulder-l'), this.body, h('span', 'isla-shoulder isla-shoulder-r'));
      host.append(this.root);
      this.views = {};
      this.current = null;
      this.w = new Spring(200, 0.44, 0.74);
      this.h = new Spring(32, 0.5, 0.72);
      this.r = new Spring(16, 0.42, 0.9);
      this.s = new Spring(this.opts.scale, 0.5, 0.86, 0.001);
      this.job = (dt) => {
        this.w.step(dt);
        this.h.step(dt);
        this.r.step(dt);
        this.s.step(dt);
        this.paint();
        return this.w.moving || this.h.moving || this.r.moving || this.s.moving;
      };
      this.paint();
    }

    // Builds (or rebuilds) the content of a state.
    define(name, data) {
      const old = this.views[name];
      const view = Views[data && data.view ? data.view : name](data || {});
      view.name = name;
      view.el.classList.add('isla-view');
      view.el.dataset.state = name;
      if (old) {
        old.el.replaceWith(view.el);
        if (this.current === name) view.el.classList.add('is-shown');
      } else this.body.append(view.el);
      view.el.inert = this.current !== name;
      if (view.onResize !== undefined || 'onResize' in view) view.onResize = () => this.refit(name);
      this.views[name] = view;
      this.measure(view);
      return view;
    }

    measure(view) {
      const el = view.el;
      if (view.w === 'auto') {
        if (view.widths === undefined) view.widths = compactWidths(view);
        view.width = view.media ? view.widths.media : view.widths.base;
        view.height = view.h;
      } else if (view.w === 'fit') {
        el.style.width = 'max-content';
        const row = el.firstElementChild;
        view.width = Math.max(view.minW || 0, Math.ceil(row.scrollWidth) + (view.pad || 0));
        view.height = view.h;
      } else {
        view.width = view.w;
        el.style.width = view.width + 'px';
        if (view.h) view.height = view.h;
        else {
          el.style.height = 'auto';
          view.height = Math.ceil(el.offsetHeight);
        }
      }
      el.style.width = view.width + 'px';
      el.style.height = view.height + 'px';
    }

    // Slides album art and the waveform into the compact pill (or out).
    music(on) {
      const view = this.views.compact;
      if (!view) return;
      view.setMusic(on);
      this.refit('compact');
    }

    // Fonts arriving late change text widths: measure every state again.
    remeasure() {
      for (const view of Object.values(this.views)) {
        delete view.widths;
        this.measure(view);
      }
      if (this.current) this.target(this.views[this.current]);
    }

    refit(name) {
      const view = this.views[name];
      if (!view) return;
      this.measure(view);
      if (this.current === name) this.target(view);
    }

    target(view) {
      const growing = !RESTING.includes(view.name);
      this.w.response = growing ? 0.44 : 0.38;
      this.w.damping = growing ? 0.74 : 0.86;
      this.h.response = growing ? 0.5 : 0.4;
      this.h.damping = growing ? 0.72 : 0.88;
      this.w.set(view.width);
      this.h.set(view.height);
      this.r.set(view.radius);
      if (this.opts.fit) this.s.set(this.opts.fit(view.width));
      Ticker.add(this.job);
      this.paint();
    }

    show(name) {
      const view = this.views[name];
      if (!view) throw new Error('Isla: unknown state ' + name);
      if (this.current && this.current !== name) {
        const prev = this.views[this.current];
        prev.el.classList.remove('is-shown');
        prev.el.inert = true;
      }
      this.current = name;
      this.root.dataset.state = name;
      view.el.inert = false;
      // Force a style flush so the incoming transition always runs.
      void view.el.offsetWidth;
      view.el.classList.add('is-shown');
      this.target(view);
      if (this.opts.onState) this.opts.onState(name);
    }

    setScale(scale) {
      this.s.set(scale);
      Ticker.add(this.job);
    }

    // Re-applies `fit` to the state on screen (viewport resized).
    refitScale() {
      if (this.opts.fit && this.current) this.setScale(this.opts.fit(this.views[this.current].width));
    }

    // Jump straight to the resting size (exports, first paint).
    settle() {
      this.w.snap();
      this.h.snap();
      this.r.snap();
      this.s.snap();
      this.paint();
    }

    paint() {
      const w = this.w.value, hgt = this.h.value;
      const r = Math.max(0, Math.min(this.r.value, hgt / 2, w / 2));
      this.body.style.width = w + 'px';
      this.body.style.height = hgt + 'px';
      this.body.style.borderBottomLeftRadius = r + 'px';
      this.body.style.borderBottomRightRadius = r + 'px';
      const shadow = 0.55 * Math.max(0, Math.min(1, (hgt - 32) / 40));
      this.body.style.setProperty('--shadow', shadow.toFixed(3));
      this.root.style.transform = `scale(${this.s.value})`;
    }
  }

  window.Isla.Island = Island;
})();
