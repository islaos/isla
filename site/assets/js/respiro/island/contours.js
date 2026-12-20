// The depth lines around a hanging pill, drawn into an svg. Adds contours to window.Respiro.
(function () {
  'use strict';

  const { SH } = window.Respiro;

  // Depth lines around a hanging pill, like a chart's bathymetry.
  function outline(cx, w, h, r, s) {
    const x0 = cx - w / 2;
    const x1 = cx + w / 2;
    r = Math.min(r, h, w / 2);
    s = Math.max(0, Math.min(s, h - r));
    return `M${x0 - s} 0A${s} ${s} 0 0 1 ${x0} ${s}V${h - r}A${r} ${r} 0 0 0 ${x0 + r} ${h}H${x1 - r}A${r} ${r} 0 0 0 ${x1} ${h - r}V${s}A${s} ${s} 0 0 1 ${x1 + s} 0`;
  }
  function contours(svg, { w, h, r, ps, n = 14, gap = 22, grow = 1.18 }) {
    if (!svg) return;
    const W = Math.min(2400, (w + 2 * n * gap * grow + 400) * ps);
    const H = (h + n * gap * grow + 40) * ps;
    const cx = W / 2;
    svg.setAttribute('width', W);
    svg.setAttribute('height', H);
    svg.setAttribute('viewBox', `0 0 ${W} ${H}`);
    let out = '';
    for (let i = 1; i <= n; i++) {
      const o = (i * gap + i * i * 0.9) * ps;
      out += `<path d="${outline(cx, w * ps + 2 * o, h * ps + o, r * ps + o * 0.6, SH * ps + o * 0.5)}" style="opacity:${(1 - i / (n + 1)).toFixed(3)}"/>`;
    }
    svg.innerHTML = out;
  }

  Object.assign(window.Respiro, { contours });
})();
