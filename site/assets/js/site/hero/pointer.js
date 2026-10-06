// The hero island under the pointer and the keyboard: click to open, wheel to page, / and Esc.
(function () {
  'use strict';

  const hero = window.IslaSite.hero;
  const { top, tour, markState, showManual, stopTour } = hero;

  // Hovering does nothing (the shell's default). A click opens what is on
  // the pill: the panel from Home, a glance's card from that glance.
  const isRow = (name) => name === 'compact' || name.startsWith('g-');
  const isCard = (name) => name === 'expanded' || name.startsWith('c-');

  // 8 s without input on a glance sends the pill back to rest (the
  // shell's idle return), unless the pointer is on it.
  let idle = 0;
  let over = false;
  const armIdle = () => {
    clearTimeout(idle);
    if (tour.glance === 0) return;
    idle = setTimeout(() => {
      if (over || !isRow(top.current) || tour.mode !== 'hero') return armIdle();
      hero.rest();
    }, 8000);
  };
  top.body.addEventListener('pointerenter', () => (over = true));
  top.body.addEventListener('pointerleave', () => {
    over = false;
    armIdle();
  });

  top.body.addEventListener('click', () => {
    if (tour.mode !== 'hero' || !isRow(top.current)) return;
    stopTour();
    clearTimeout(idle);
    top.show(hero.cardOf(tour.glance));
    markState(tour.glance === 0 ? 'expanded' : 'glances');
  });

  // One wheel notch steps one glance, then the wheel rests for 140 ms.
  let lock = 0;
  top.body.addEventListener(
    'wheel',
    (e) => {
      if (tour.mode !== 'hero' || !isRow(top.current)) return;
      e.preventDefault();
      const now = performance.now();
      if (now < lock) return;
      const d = Math.abs(e.deltaX) > Math.abs(e.deltaY) ? e.deltaX : e.deltaY;
      // Pixel deltas below 4 are touchpad noise; line or page deltas are notches.
      if (e.deltaMode === 0 && Math.abs(d) < 4) return;
      lock = now + 140;
      stopTour();
      hero.glanceTo(tour.glance + Math.sign(d));
      markState(tour.glance === 0 ? 'compact' : 'glances');
      armIdle();
    },
    { passive: false }
  );

  document.addEventListener('keydown', (e) => {
    const typing = e.target instanceof HTMLInputElement || e.target instanceof HTMLTextAreaElement;
    if (typing || tour.mode !== 'hero') return;
    if (e.key === '/') {
      e.preventDefault();
      showManual('launcher');
    } else if (e.key === 'Escape' && isCard(top.current)) {
      hero.glanceTo(tour.glance);
      markState(tour.glance === 0 ? 'compact' : 'glances');
      armIdle();
    } else if (e.key === 'Escape' && top.current !== 'compact') {
      showManual('compact');
    }
  });
})();
