// The hero's Batimetria: faint Laguna depth contours around the resting pill, drawn once (static, so nothing moves under reduced motion).
(function () {
  'use strict';

  const { $, hero } = window.IslaSite;

  // The resting pill with music (120 by 32, radius 16) with IslaShape's 9 px
  // shoulders, and the brand reference hero's rings (hero-1440x900): each
  // one 15 * i^1.32 px out, its shoulder opening by 0.55 of that, fading
  // from 0.12 with depth and stopping 24 px above the copy.
  const PILL = { w: 120, h: 32, r: 16, s: 9 };
  const RINGS = { count: 20, gap: 15, growth: 1.32, open: 0.55, opacity: 0.12, clear: 24 };
  const f = (n) => +n.toFixed(3);

  // Open outline of a hanging pill centred on x = 0, with no top edge:
  // shoulder, side, bottom, side, shoulder (the brand kit's pillOutline).
  function outline(w, h, r, s) {
    r = Math.max(0, Math.min(r, h, w / 2));
    s = Math.max(0, Math.min(s, h - r));
    const x = w / 2;
    return (
      `M${f(-x - s)} 0A${f(s)} ${f(s)} 0 0 1 ${f(-x)} ${f(s)}V${f(h - r)}A${f(r)} ${f(r)} 0 0 0 ${f(-x + r)} ${f(h)}` +
      `H${f(x - r)}A${f(r)} ${f(r)} 0 0 0 ${f(x)} ${f(h - r)}V${f(s)}A${f(s)} ${f(s)} 0 0 1 ${f(x + s)} 0`
    );
  }

  const section = $('.hero');
  const copy = $('.hero-copy');
  const svg = document.createElementNS('http://www.w3.org/2000/svg', 'svg');
  svg.setAttribute('class', 'hero-bathy');
  svg.setAttribute('aria-hidden', 'true');
  svg.setAttribute('focusable', 'false');
  section.prepend(svg);

  function draw() {
    const width = section.clientWidth;
    const until = Math.max(0, copy.getBoundingClientRect().top - section.getBoundingClientRect().top - RINGS.clear);
    const k = hero.heroScale(PILL.w);
    const pill = { w: PILL.w * k, h: PILL.h * k, r: PILL.r * k, s: PILL.s * k };
    const rings = [];
    for (let i = 1; i <= RINGS.count; i++) {
      const d = RINGS.gap * Math.pow(i, RINGS.growth);
      if (pill.h + d > until) break;
      rings.push(outline(pill.w + 2 * d, pill.h + d, pill.r + d, pill.s + d * RINGS.open));
    }
    const n = rings.length;
    svg.setAttribute('viewBox', `0 0 ${width} ${f(until)}`);
    svg.setAttribute('width', width);
    svg.setAttribute('height', f(until));
    svg.innerHTML =
      `<g transform="translate(${f(width / 2)} 0)">` +
      rings.map((d, i) => `<path d="${d}" stroke-opacity="${f(RINGS.opacity * (1 - (i + 1) / (n + 2)))}"/>`).join('') +
      '</g>';
  }

  let frame = 0;
  const redraw = () => {
    cancelAnimationFrame(frame);
    frame = requestAnimationFrame(draw);
  };
  draw();
  window.addEventListener('resize', redraw);
  document.fonts.ready.then(redraw);
})();
