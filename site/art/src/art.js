// Shared artwork runtime: waits for fonts and images, draws the bathymetry contours and flags html[data-ready].
// Geometry and tokens come from the brand kit in kit/ (window.Isla).
(function () {
  'use strict';

  const FACES = [
    '400 16px "Isla Heros"',
    '700 16px "Isla Heros"',
    '400 16px "Isla Instrument"',
    '600 16px "Isla Instrument"',
  ];
  const GLYPH = '\u{F05A9}';

  async function settle() {
    await Promise.all([
      ...FACES.map((face) => document.fonts.load(face)),
      document.fonts.load('16px "Isla Glyphs"', GLYPH),
    ]);
    await document.fonts.ready;
    await Promise.all([...document.images].map((img) => img.decode().catch(() => {})));
  }

  // Top edge (y) of an element in artboard px.
  function top(sel) {
    const art = document.querySelector('.art').getBoundingClientRect();
    return document.querySelector(sel).getBoundingClientRect().top - art.top;
  }

  // Contours around a pill hanging at the artboard's centre. o: state (a
  // shell state name), k (pill scale), count, gap, growth, until (deepest y
  // a contour may reach), color, opacity (of the first contour, fading with
  // depth), width (stroke px).
  function contours(svg, o) {
    const art = document.querySelector('.art');
    const W = art.offsetWidth,
      H = art.offsetHeight;
    const st = Isla.S.states[o.state];
    const k = o.k || 1;
    const sc = { w: st.w * k, h: st.h * k, r: st.r * k, s: Isla.S.shoulder * k };
    let rings = Isla.bathymetry(sc, { count: o.count, gap: o.gap, growth: o.growth, open: o.open });
    if (o.until != null) rings = rings.filter((c) => sc.h + c.depth <= o.until);
    const n = rings.length;
    svg.setAttribute('viewBox', `0 0 ${W} ${H}`);
    svg.setAttribute('width', W);
    svg.setAttribute('height', H);
    svg.innerHTML =
      `<g transform="translate(${W / 2} 0)" fill="none" stroke="${o.color}" stroke-width="${o.width || 1.5}" stroke-linejoin="round" stroke-linecap="round">` +
      rings.map((c) => `<path d="${c.d}" stroke-opacity="${Isla.f(o.opacity * (1 - c.i / (n + 2)))}"/>`).join('') +
      '</g>';
    return rings;
  }

  // Run draw() once fonts and images are in, then flag the page as ready.
  async function ready(draw) {
    await settle();
    if (draw) draw();
    await new Promise((r) => requestAnimationFrame(() => requestAnimationFrame(r)));
    document.documentElement.dataset.ready = '1';
  }

  window.Art = { top, contours, ready };
})();
