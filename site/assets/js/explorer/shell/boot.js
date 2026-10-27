// Starts the explorer once its scripts are in: the pill's click and wheel, the / and Esc keys, stopping off screen, and the loader's first action.
(function () {
  'use strict';

  const X = window.IslaExplorer;
  const desk = X.desk;
  const island = desk.island;

  const typing = (t) => t instanceof HTMLInputElement || t instanceof HTMLTextAreaElement || (t && t.isContentEditable);
  // The pill at rest is the desk's own: a click opens the panel, the wheel pages glances.
  const atRest = () => island.current === 'compact' && !(X.current && X.current.tier === 'try');

  island.body.addEventListener('click', () => atRest() && X.play('panel', { via: 'click' }));
  island.body.addEventListener(
    'wheel',
    (e) => {
      if (!atRest()) return;
      e.preventDefault();
      X.play('glances', { delta: Math.sign(e.deltaY || e.deltaX) });
    },
    { passive: false }
  );

  // The desk on screen: `/` opens the map (the list on a phone), Esc steps back.
  let inView = true;
  document.addEventListener('keydown', (e) => {
    if (!inView || e.ctrlKey || e.metaKey || e.altKey) return;
    if (e.key === '/' && !typing(e.target)) {
      e.preventDefault();
      return desk.phone ? X.phone.show() : X.map.toggle();
    }
    if (e.key !== 'Escape' || e.defaultPrevented) return;
    if (X.map.open) return X.map.close(true);
    if (X.tour.playing) return X.tour.stop(true);
    if (X.escape()) e.preventDefault();
  });

  // Nobody watches the desk off screen: the tour and the play stop there.
  new IntersectionObserver(([entry]) => {
    inView = entry.isIntersecting;
    if (inView) return;
    X.tour.stop(false);
    X.map.close();
    if (X.current) X.rest();
  }).observe(desk.screen);

  window.matchMedia('(prefers-reduced-motion: reduce)').addEventListener('change', () => X.tour.stop(true));

  // A phone and a computer get different desks: whatever played ends.
  X.reflow = () => {
    X.tour.stop(false);
    X.map.close();
    X.phone.hide();
    X.rest();
  };

  // The loader's actions: the map, the tour, the phone's list, or a feature id.
  X.start = (action, detail) => {
    if (action === 'map') return desk.phone ? X.phone.show() : X.map.toggle();
    if (action === 'list') return X.phone.show();
    if (action === 'tour') return X.tour.toggle();
    X.play(action, detail);
  };

  X.root.dataset.view = 'idle';
  desk.ready = true;
})();
