// The island's motion: the spring constants, the 240 Hz integrator that steps them and the paint that
// turns the current size into a clip and two shoulders. Runs before island.js; adds them to window.Respiro.
(function () {
  'use strict';

  const { SH, MAXW, MAXH } = window.Respiro;

  // Spring constants from response (s) and damping fraction: growing opens a touch bouncy, tucking settles flat.
  const SPR = { grow: { w: [0.44, 0.74], h: [0.5, 0.72] }, tuck: { w: [0.38, 0.86], h: [0.4, 0.88] }, r: [0.42, 0.9] };
  const kc = ([resp, damp]) => ({ k: ((2 * Math.PI) / resp) ** 2, c: (4 * Math.PI * damp) / resp });

  // One frame of the springs, solved in 1/240 s steps; false once every axis has settled.
  function integrate(isl, now) {
    let dt = Math.min(0.064, (now - isl.last) / 1000);
    isl.last = now;
    const h = 1 / 240;
    while (dt > 1e-6) {
      const st = Math.min(h, dt);
      dt -= st;
      for (const a of ['w', 'h', 'r']) {
        const { k, c } = isl.p[a];
        const acc = -k * (isl.x[a] - isl.t[a]) - c * isl.v[a];
        isl.v[a] += acc * st;
        isl.x[a] += isl.v[a] * st;
      }
    }
    const moving = ['w', 'h', 'r'].some((a) => Math.abs(isl.x[a] - isl.t[a]) > 0.05 || Math.abs(isl.v[a]) > 0.05);
    if (!moving) {
      isl.x = { ...isl.t };
      isl.v = { w: 0, h: 0, r: 0 };
    }
    return moving;
  }

  // The body's clip and the shoulders' positions for the current size.
  function paint(isl) {
    const w = Math.max(0, Math.min(MAXW, isl.x.w));
    const h = Math.max(0, Math.min(MAXH, isl.x.h));
    const r = Math.max(0, Math.min(isl.x.r, h / 2, w / 2));
    const side = (MAXW - w) / 2;
    isl.body.style.clipPath = `inset(0 ${side.toFixed(2)}px ${(MAXH - h).toFixed(2)}px ${side.toFixed(2)}px round 0 0 ${r.toFixed(2)}px ${r.toFixed(2)}px)`;
    const s = Math.min(SH, h) / SH;
    isl.shL.style.transform = `translateX(${side.toFixed(2)}px) scale(${s.toFixed(3)})`;
    isl.shR.style.transform = `translateX(${(SH + MAXW - side).toFixed(2)}px) scale(${s.toFixed(3)})`;
  }

  Object.assign(window.Respiro, { SPR, kc, integrate, paint });
})();
