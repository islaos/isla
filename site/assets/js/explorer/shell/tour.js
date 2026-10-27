// Play the tour: a reel of every tier A feature's scripted steps in the map's order, stopped by any input on the desk; under reduced motion it waits for Next stop.
(function () {
  'use strict';

  const { $ } = window.IslaSite;
  const X = window.IslaExplorer;
  const F = window.IslaFeatures;
  const button = $('#ex-tour');
  const PAUSE = 700;

  let list = [];
  let i = 0;
  let timer = 0;

  const label = (on) => {
    button.textContent = on ? 'Stop the tour' : 'Play the tour';
    button.setAttribute('aria-pressed', on ? 'true' : 'false');
  };

  function controls() {
    const out = [{ label: `Tour: ${i} of ${list.length}`, info: true }];
    if (X.tour.manual) out.push({ label: 'Next stop', run: () => X.tour.next(), keep: true });
    out.push({ label: 'Stop the tour', run: () => X.tour.stop(true) });
    X.caption.controls(out);
  }

  X.tour = {
    playing: false,
    manual: false,
    start() {
      // The map's reading order: its columns, top to bottom.
      const order = F.columns().flat();
      list = F.all()
        .slice()
        .sort((a, b) => order.indexOf(a.area) - order.indexOf(b.area))
        .filter((f) => X.tierOf(f.id) === 'try' && X.views[f.id].watch)
        .map((f) => f.id);
      i = 0;
      this.playing = true;
      this.manual = window.Isla.reduced();
      label(true);
      X.map.close();
      this.next();
    },
    next() {
      clearTimeout(timer);
      if (!this.playing) return;
      if (i >= list.length) return this.stop(true);
      const id = list[i++];
      const steps = X.views[id].watch;
      X.play(id, this.manual ? { tour: this, step: steps.length - 1 } : { tour: this });
      controls();
    },
    // The runner calls this once a feature's last step has held.
    done() {
      if (this.playing && !this.manual) timer = setTimeout(() => this.next(), PAUSE);
    },
    stop(rest) {
      if (!this.playing) return;
      this.playing = false;
      clearTimeout(timer);
      label(false);
      if (rest) X.rest();
    },
    toggle() {
      return this.playing ? this.stop(true) : this.start();
    },
  };

  // Any input on the desk or the caption, other than the tour's own buttons, ends the tour.
  const interrupt = (e) => {
    if (!X.tour.playing || e.target.closest('#ex-ctl, #ex-tour')) return;
    X.tour.stop(false);
    X.caption.controls([]);
  };
  X.root.addEventListener('pointerdown', interrupt, true);
  X.root.addEventListener('keydown', interrupt, true);
})();
