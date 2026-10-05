// The hero island under the pointer and the keyboard: hover, click, / and Esc.
(function () {
  'use strict';

  const { top, tour, runStep, showManual, markState } = window.IslaSite.hero;

  // Hover opens the island after 110 ms and lets go 320 ms after the pointer
  // leaves, like IslaWindow.qml. A click on the resting pill opens it at once.
  let hoverIn = 0, hoverOut = 0;
  top.body.addEventListener('pointerenter', (e) => {
    if (e.pointerType !== 'mouse' || tour.mode !== 'hero') return;
    clearTimeout(hoverOut);
    hoverIn = setTimeout(() => {
      if (['compact', 'peek', 'volume', 'layout'].includes(top.current)) {
        tour.hovering = true;
        tour.token++;
        clearTimeout(tour.timer);
        top.show('expanded');
        markState('expanded');
      }
    }, 110);
  });
  top.body.addEventListener('pointerleave', (e) => {
    if (e.pointerType !== 'mouse' || tour.mode !== 'hero') return;
    clearTimeout(hoverIn);
    if (!tour.hovering) return;
    hoverOut = setTimeout(() => {
      tour.hovering = false;
      top.show('compact');
      markState('compact');
      if (tour.playing) {
        tour.step = 0;
        tour.timer = setTimeout(runStep, 1200);
      }
    }, 320);
  });
  top.body.addEventListener('click', () => {
    if (tour.mode === 'hero' && top.current === 'compact') showManual('expanded');
  });

  document.addEventListener('keydown', (e) => {
    const typing = e.target instanceof HTMLInputElement || e.target instanceof HTMLTextAreaElement;
    if (e.key === '/' && !typing && tour.mode === 'hero') {
      e.preventDefault();
      showManual('launcher');
    } else if (e.key === 'Escape' && tour.mode === 'hero' && top.current !== 'compact' && !typing) {
      showManual('compact');
    }
  });
})();
