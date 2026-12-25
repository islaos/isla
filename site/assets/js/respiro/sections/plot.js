// The spring plot, drawn from the same engine as the pill. Runs after island.js (window.Respiro).
(function () {
  'use strict';

  const { $, kc } = window.Respiro;

  function springCurve(resp, damp, T = 1, n = 240) {
    const { k, c } = kc([resp, damp]);
    let x = 0;
    let v = 0;
    let t = 0;
    const pts = [[0, 0]];
    const h = 1 / 960;
    for (let i = 1; i <= n; i++) {
      const tEnd = (i * T) / n;
      while (t < tEnd) {
        const a = -k * (x - 1) - c * v;
        v += a * h;
        x += v * h;
        t += h;
      }
      pts.push([tEnd, x]);
    }
    return pts;
  }
  function buildPlot() {
    const svg = $('#plot');
    const W = 520;
    const H = 180;
    const L = 28;
    const R = 8;
    const Tp = 18;
    const B = 26;
    const sx = (t) => L + t * (W - L - R);
    const sy = (y) => H - B - (y / 1.15) * (H - B - Tp);
    const path = (pts) => pts.map(([t, y], i) => `${i ? 'L' : 'M'}${sx(t).toFixed(1)} ${sy(y).toFixed(1)}`).join('');
    svg.innerHTML =
      `<line class="ax" x1="${L}" y1="${H - B}" x2="${W - R}" y2="${H - B}"/><line class="tg" x1="${L}" y1="${sy(1)}" x2="${W - R}" y2="${sy(1)}"/>` +
      `<text x="${L - 6}" y="${sy(1) + 4}" text-anchor="end">1</text><text x="${L - 6}" y="${H - B + 4}" text-anchor="end">0</text>` +
      [0, 0.25, 0.5, 0.75, 1]
        .map((t) => `<text x="${sx(t)}" y="${H - 6}" text-anchor="middle">${t === 0 ? '0' : t + ' s'}</text>`)
        .join('') +
      `<path class="o" d="${path(springCurve(0.5, 0.72))}"/><path class="c" d="${path(springCurve(0.4, 0.88))}"/>`;
  }

  buildPlot();
})();
