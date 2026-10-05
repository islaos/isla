// Picker tray: the bud's places, its strip of tiles and the spring that grows its neck.
(function () {
  'use strict';

  const { Spring, Ticker, h } = window.Isla;
  const { nextId } = window.IslaFiles;

  const gap = 32, neckWidth = 200, fillet = 16, trayHeight = 230;
  const PICK_PLACES = [
    ['recent:', 'Recent', 'recent'],
    ['~/Pictures', 'Pictures', 'pictures'],
    ['~/Pictures/Screenshots', 'Screenshots', 'screenshots'],
    ['~/Videos', 'Videos', 'videos'],
    ['~/Downloads', 'Downloads', 'downloads'],
  ];

  // The strip of big tiles: a listbox the wheel scrolls sideways.
  function makeStrip() {
    const strip = h('div', 'bud-strip');
    strip.tabIndex = 0;
    strip.setAttribute('role', 'listbox');
    strip.setAttribute('aria-multiselectable', 'true');
    strip.setAttribute('aria-label', 'Files to attach');
    strip.id = nextId('bud-strip');
    strip.addEventListener('wheel', (e) => {
      if (Math.abs(e.deltaY) > Math.abs(e.deltaX)) {
        strip.scrollLeft += e.deltaY;
        e.preventDefault();
      }
    }, { passive: false });
    return strip;
  }

  // Sizes the bud `el` and returns its spring with `paint` and `animate`:
  // the neck grows with the spring and the body drops and fades in.
  function budMotion(el, neck, body, d, state) {
    el.style.width = d.width + 'px';
    el.style.height = gap + trayHeight + 'px';
    el.hidden = true;
    const spring = new Spring(0, 0.46, 0.7, 0.002);
    const paint = () => {
      const p = Math.max(0, spring.value);
      const nh = Math.max(0, gap * p);
      const r = Math.min(fillet, nh / 2);
      neck.style.height = nh + 'px';
      neck.style.width = neckWidth + 2 * r + 'px';
      neck.style.setProperty('--r', r + 'px');
      body.style.transform = `translateY(${nh - gap}px) scale(${0.94 + 0.06 * Math.min(1, p)})`;
      body.style.opacity = Math.min(1, p * 1.6);
      el.hidden = spring.value < 0.01 && !state.open;
    };
    const animate = () => {
      el.hidden = false;
      if (!spring.moving) return paint();
      Ticker.add((dt) => {
        spring.step(dt);
        paint();
        return spring.moving;
      });
    };
    return { spring, paint, animate };
  }

  Object.assign(window.IslaFiles, { PICK_PLACES, makeStrip, budMotion });
})();
