// Brand kit for the artwork, part 1: tokens, tile, pill and bathymetry geometry.
// Ported from the identity package's kit/brand.js (only what the artwork
// draws). Creates window.Isla; marks.js, views.js and hydrate.js extend it.
(function () {
  'use strict';

  const f = (n) => +(+n).toFixed(3);

  // Lagoon ramp and the shell's state sizes (px, body only, shoulders
  // excluded), quoted from the QML views. rest is the default resting pill
  // (the clock alone); music is rest while something plays.
  const L = {
    50: '#e9f7ff',
    100: '#d6eeff',
    200: '#b7dfff',
    300: '#92ccff',
    400: '#6eb9ff',
    500: '#49a2fe',
    600: '#2b82d9',
    700: '#1e65aa',
    800: '#17497b',
    900: '#0d2c4d',
    950: '#031020',
  };
  const S = {
    shoulder: 9, // IslaShape.qml: concave fillet between the edge and the body
    states: {
      rest: { w: 68, h: 32, r: 16 },
      music: { w: 120, h: 32, r: 16 },
      peek: { w: 360, h: 56, r: 26 },
      notification: { w: 430, h: 120, r: 28 },
      launcher: { w: 460, h: 270, r: 28 },
      app: { w: 640, h: 400, r: 28 },
    },
  };

  // Smoothed square with continuous corners, a port of squircle() in
  // icons/generate.py (xi = 0.6). Absolute commands, origin (x, y), side n.
  function squircle(x, y, n, R, xi = 0.6) {
    const p = (1 + xi) * R;
    const arc = (Math.PI / 180) * 90 * (1 - xi);
    const asl = Math.sin(arc / 2) * R * Math.SQRT2;
    const alpha = (Math.PI / 180) * ((90 - 90 * (1 - xi)) / 2);
    const p34 = R * Math.tan(alpha / 2);
    const beta = (Math.PI / 180) * 45 * xi;
    const c = p34 * Math.cos(beta);
    const d = c * Math.tan(beta);
    const b = (p - asl - c - d) / 3;
    const a = 2 * b;
    return (
      `M${f(x + n - p)} ${f(y)}c${f(a)} 0 ${f(a + b)} 0 ${f(a + b + c)} ${f(d)}a${f(R)} ${f(R)} 0 0 1 ${f(asl)} ${f(asl)}` +
      `c${f(d)} ${f(c)} ${f(d)} ${f(b + c)} ${f(d)} ${f(a + b + c)}L${f(x + n)} ${f(y + n - p)}` +
      `c0 ${f(a)} 0 ${f(a + b)} ${f(-d)} ${f(a + b + c)}a${f(R)} ${f(R)} 0 0 1 ${f(-asl)} ${f(asl)}` +
      `c${f(-c)} ${f(d)} ${f(-(b + c))} ${f(d)} ${f(-(a + b + c))} ${f(d)}L${f(x + p)} ${f(y + n)}` +
      `c${f(-a)} 0 ${f(-(a + b))} 0 ${f(-(a + b + c))} ${f(-d)}a${f(R)} ${f(R)} 0 0 1 ${f(-asl)} ${f(-asl)}` +
      `c${f(-d)} ${f(-c)} ${f(-d)} ${f(-(b + c))} ${f(-d)} ${f(-(a + b + c))}L${f(x)} ${f(y + p)}` +
      `c0 ${f(-a)} 0 ${f(-(a + b))} ${f(d)} ${f(-(a + b + c))}a${f(R)} ${f(R)} 0 0 1 ${f(asl)} ${f(-asl)}` +
      `c${f(c)} ${f(-d)} ${f(b + c)} ${f(-d)} ${f(a + b + c)} ${f(-d)}Z`
    );
  }
  // The icon theme's tile radius: 10.8 on the 48 master, 4.1 on the 18.
  const tileRadius = (n) => (n <= 18 ? (4.1 * n) / 18 : 0.225 * n);
  const tilePath = (n, x = 0, y = 0) => squircle(x, y, n, tileRadius(n));

  // The island: square top on y = 0, concave shoulders of size s flaring
  // into the edge, bottom corners of radius r. Body spans x = s .. s + w.
  // Same as IslaShape.qml.
  function pillPath(w, h, r, s = S.shoulder) {
    s = Math.max(0, Math.min(s, h));
    r = Math.max(0, Math.min(r, h / 2, w / 2));
    const W = w + 2 * s;
    const body =
      `M${f(s)} 0H${f(W - s)}V${f(h - r)}A${f(r)} ${f(r)} 0 0 1 ${f(W - s - r)} ${f(h)}` +
      `H${f(s + r)}A${f(r)} ${f(r)} 0 0 1 ${f(s)} ${f(h - r)}Z`;
    if (!s) return body;
    const left = `M${f(s)} 0V${f(s)}A${f(s)} ${f(s)} 0 0 0 0 0Z`;
    const right = `M${f(W - s)} 0V${f(s)}A${f(s)} ${f(s)} 0 0 1 ${f(W)} 0Z`;
    return body + left + right;
  }

  // Open outline of a hanging pill centred on x = 0, for stroked contour
  // lines (no top edge): shoulder, side, bottom, side, shoulder.
  function pillOutline(w, h, r, s) {
    r = Math.max(0, Math.min(r, h, w / 2));
    s = Math.max(0, Math.min(s, h - r));
    const x = w / 2;
    return (
      `M${f(-x - s)} 0A${f(s)} ${f(s)} 0 0 1 ${f(-x)} ${f(s)}V${f(h - r)}A${f(r)} ${f(r)} 0 0 0 ${f(-x + r)} ${f(h)}` +
      `H${f(x - r)}A${f(r)} ${f(r)} 0 0 0 ${f(x)} ${f(h - r)}V${f(s)}A${f(s)} ${f(s)} 0 0 1 ${f(x + s)} 0`
    );
  }

  // Bathymetry, the brand pattern: depth contours around a hanging pill.
  // Offsets grow with depth (gap * i^growth); each contour is wider, deeper
  // and rounder, with a shoulder that opens as it goes. Returns [{d, depth,
  // i}] centred on x = 0, y = 0 at the edge.
  function bathymetry(st, o = {}) {
    const count = o.count ?? 9,
      gap = o.gap ?? 14,
      growth = o.growth ?? 1.32,
      open = o.open ?? 0.55;
    const s0 = st.s ?? S.shoulder;
    const out = [];
    for (let i = 1; i <= count; i++) {
      const d = gap * Math.pow(i, growth);
      out.push({ i, depth: d, d: pillOutline(st.w + 2 * d, st.h + d, st.r + d, s0 + d * open) });
    }
    return out;
  }

  window.Isla = { S, L, f, squircle, tileRadius, tilePath, pillPath, pillOutline, bathymetry };
})();
