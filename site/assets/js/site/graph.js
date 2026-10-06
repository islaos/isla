// The spring graph: the island's height spring, sampled at the chosen refresh rate.
(function () {
  'use strict';

  const { Spring } = window.Isla;
  const S = window.IslaSite;
  const { $, $$ } = S;
  const canvas = $('#spring-graph');
  const readout = $('#graph-readout');
  let hz = 240;

  function simulate(response, damping, rate) {
    // Height spring, 32 px (compact) to 342 px (launcher), sampled per frame.
    const from = 32, to = 342;
    const s = new Spring(from, response, damping, 0.04);
    s.target = to;
    s.moving = true;
    const pts = [[0, 0]];
    let t = 0, peak = 0, settle = 0;
    const dt = 1 / rate;
    while (t < 1.2) {
      t += dt;
      if (s.moving) {
        s.step(dt);
        if (!s.moving) settle = t;
      }
      const n = (s.value - from) / (to - from);
      peak = Math.max(peak, n);
      pts.push([t, n]);
    }
    return { pts, peak, settle };
  }
  function curve(response, damping) {
    return simulate(response, damping, 2000).pts;
  }

  function drawGraph() {
    if (!canvas) return;
    const ctx = canvas.getContext('2d');
    const dpr = Math.min(2, window.devicePixelRatio || 1);
    const W = 640, H = 300;
    if (canvas.width !== W * dpr) {
      canvas.width = W * dpr;
      canvas.height = H * dpr;
    }
    ctx.setTransform(dpr, 0, 0, dpr, 0, 0);
    ctx.clearRect(0, 0, W, H);
    const accent = getComputedStyle(document.documentElement).getPropertyValue('--accent').trim() || '#49a2fe';
    const pad = { l: 40, r: 16, t: 24, b: 32 };
    const X = (t) => pad.l + (t / 1.2) * (W - pad.l - pad.r);
    const Y = (v) => pad.t + (1 - v / 1.15) * (H - pad.t - pad.b);
    ctx.font = '12px "Instrument Sans", sans-serif';
    ctx.lineWidth = 1;
    ctx.strokeStyle = 'rgba(255,255,255,0.08)';
    ctx.fillStyle = 'rgba(255,255,255,0.48)';
    for (const t of [0, 0.2, 0.4, 0.6, 0.8, 1, 1.2]) {
      ctx.beginPath();
      ctx.moveTo(X(t), pad.t);
      ctx.lineTo(X(t), H - pad.b);
      ctx.stroke();
      ctx.fillText(t.toFixed(1) + ' s', X(t) - 10, H - 10);
    }
    ctx.setLineDash([4, 4]);
    ctx.strokeStyle = 'rgba(255,255,255,0.3)';
    ctx.beginPath();
    ctx.moveTo(pad.l, Y(1));
    ctx.lineTo(W - pad.r, Y(1));
    ctx.stroke();
    ctx.setLineDash([]);
    ctx.fillText('target', 4, Y(1) + 4);
    ctx.fillText('start', 4, Y(0) + 4);

    const grow = simulate(0.5, 0.72, hz);
    const shrinkPts = curve(0.4, 0.88);
    const line = (pts, color, width) => {
      ctx.strokeStyle = color;
      ctx.lineWidth = width;
      ctx.beginPath();
      pts.forEach(([t, v], i) => (i ? ctx.lineTo(X(t), Y(v)) : ctx.moveTo(X(t), Y(v))));
      ctx.stroke();
    };
    line(shrinkPts, 'rgba(255,255,255,0.5)', 1.5);
    line(curve(0.5, 0.72), accent, 2);
    ctx.fillStyle = '#ffffff';
    for (const [t, v] of grow.pts) {
      if (t > 1.2) break;
      ctx.beginPath();
      ctx.arc(X(t), Y(v), hz > 200 ? 1.1 : 1.5, 0, Math.PI * 2);
      ctx.fill();
    }
    ctx.fillStyle = accent;
    ctx.fillText('growing, 0.50 s / 0.72', X(0.5), Y(1.08));
    ctx.fillStyle = 'rgba(255,255,255,0.6)';
    ctx.fillText('tucking in, 0.40 s / 0.88', X(0.62), Y(0.8));

    const overshoot = ((grow.peak - 1) * 100).toFixed(1);
    const frames = Math.round(grow.settle * hz);
    readout.textContent = `${hz} Hz: ${frames} frames, settled at ${grow.settle.toFixed(2)} s, ${overshoot}% overshoot.`;
    canvas.setAttribute(
      'aria-label',
      `Height spring from the resting pill to the open launcher over 1.2 seconds. Growing overshoots by ${overshoot}% and settles at ${grow.settle.toFixed(
        2
      )} s; tucking in settles without visible overshoot. Dots are frame samples at ${hz} Hz and lie on the same curve.`
    );
  }
  $$('.hz button').forEach((b) =>
    b.addEventListener('click', () => {
      hz = Number(b.dataset.hz);
      $$('.hz button').forEach((o) => o.setAttribute('aria-checked', o === b ? 'true' : 'false'));
      drawGraph();
    })
  );

  S.drawGraph = drawGraph;
})();
