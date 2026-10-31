// Starts the live desk once the explorer's scripts are in: Isla's keys while the desk is in use, Esc, the clock, rest off screen, and the loader's first action.
(function () {
  'use strict';

  const X = window.IslaExplorer;
  const desk = X.desk;

  const typing = (t) => t instanceof HTMLInputElement || t instanceof HTMLTextAreaElement || (t && t.isContentEditable);
  // The desk is in use while the pointer is over the explorer or the
  // keyboard is inside it; then Isla's keys act on it, and nothing else.
  let hover = false;
  X.root.addEventListener('pointerenter', () => (hover = true));
  X.root.addEventListener('pointerleave', () => (hover = false));
  const inUse = () => X.root.contains(document.activeElement) || (hover && !typing(document.activeElement));

  document.addEventListener(
    'keydown',
    (e) => {
      if (!inView || !inUse() || e.defaultPrevented) return;
      if (e.key === '/' && !e.altKey && !e.ctrlKey && !e.metaKey && !typing(e.target)) {
        e.preventDefault();
        return desk.phone ? X.phone.show() : X.map.toggle();
      }
      if (e.key === 'Escape') return escape(e);
      if (X.keys.onDown(e)) e.preventDefault();
    },
    true
  );
  document.addEventListener(
    'keyup',
    (e) => {
      if (inView && inUse() && X.keys.onUp(e)) e.preventDefault();
    },
    true
  );

  // Esc steps back: the menus first, then what is open on the desk.
  function escape(e) {
    if (X.simulate.open) return;
    if (X.map.open) {
      e.preventDefault();
      return X.map.close(true);
    }
    if (X.escape()) e.preventDefault();
  }

  // Off screen nobody watches the desk: what is open closes, the clock and
  // the wallpaper stop; the song and the timer wait.
  let inView = true;
  let clock = 0;
  new IntersectionObserver(([entry]) => {
    inView = entry.isIntersecting;
    clearInterval(clock);
    X.wall.offscreen(!inView);
    if (inView) {
      clock = setInterval(X.pill.tick, 1000);
      return;
    }
    X.map.close();
    X.simulate.close(false);
    if (X.current && !X.state.locked) X.rest();
  }).observe(desk.screen);

  // A phone and a computer get different desks: what was open ends.
  X.reflow = () => {
    X.map.close();
    X.phone.hide();
    X.rest();
    X.win.paint();
  };

  // The loader's actions: the map, the phone's list, Simulate, or a feature id.
  X.start = (action) => {
    if (action === 'map') return desk.phone ? X.phone.show() : X.map.toggle();
    if (action === 'list') return X.phone.show();
    if (action === 'simulate') return X.simulate.toggle();
    if (action === 'panel') return X.pill.togglePanel();
    X.reach(action);
  };

  desk.screen.tabIndex = 0;
  desk.screen.addEventListener('pointerdown', () => desk.dismissCoach());
  desk.ready = true;
})();
