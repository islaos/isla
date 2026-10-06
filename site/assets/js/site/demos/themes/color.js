// Color math for the themes demo: parsing, mixing, WCAG contrast and lightness moves, after Isla's theme service.
(function () {
  'use strict';

  // Colors are plain objects {r, g, b, a}, channels 0 to 1.
  const rgba = (r, g, b, a) => ({ r, g, b, a: a === undefined ? 1 : a });

  function parseRgb(s) {
    const m = /^rgba?\(\s*([\d.]+)\s*,\s*([\d.]+)\s*,\s*([\d.]+)\s*(?:,\s*([\d.]+)\s*)?\)$/.exec(s);
    if (!m) return null;
    const ch = [m[1], m[2], m[3]].map(Number);
    const a = m[4] === undefined ? 1 : Number(m[4]);
    if (ch.some((v) => v > 255) || a > 1) return null;
    return rgba(ch[0] / 255, ch[1] / 255, ch[2] / 255, a);
  }

  // "#rgb", "#rrggbb", "#rrggbbaa" or "rgba(r, g, b, a)"; null otherwise.
  function parse(text) {
    if (typeof text !== 'string') return null;
    const s = text.trim().toLowerCase();
    let m = /^#([0-9a-f]{3})$/.exec(s);
    if (m) return rgba(...m[1].split('').map((x) => parseInt(x + x, 16) / 255), 1);
    m = /^#([0-9a-f]{6})([0-9a-f]{2})?$/.exec(s);
    if (m) {
      const v = [0, 2, 4].map((i) => parseInt(m[1].substr(i, 2), 16) / 255);
      return rgba(v[0], v[1], v[2], m[2] ? parseInt(m[2], 16) / 255 : 1);
    }
    return parseRgb(s);
  }

  const byte = (v) => Math.max(0, Math.min(255, Math.round(v * 255)));
  const hex2 = (v) => byte(v).toString(16).padStart(2, '0');
  const triplet = (c) => [c.r, c.g, c.b].map(byte).join(', ');
  function css(c) {
    if (c.a >= 0.999) return '#' + hex2(c.r) + hex2(c.g) + hex2(c.b);
    return `rgba(${triplet(c)}, ${Math.round(c.a * 1000) / 1000})`;
  }

  const alpha = (c, a) => rgba(c.r, c.g, c.b, a);
  const mix = (a, b, t) => rgba(a.r + (b.r - a.r) * t, a.g + (b.g - a.g) * t, a.b + (b.b - a.b) * t, 1);
  const over = (c, bg) => mix(bg, c, c.a);

  function luminance(c) {
    const lin = (v) => (v <= 0.03928 ? v / 12.92 : Math.pow((v + 0.055) / 1.055, 2.4));
    return 0.2126 * lin(c.r) + 0.7152 * lin(c.g) + 0.0722 * lin(c.b);
  }
  // WCAG contrast ratio, 1 to 21; a translucent `a` is taken over `b`.
  function contrast(a, b) {
    const la = luminance(a.a < 0.999 ? over(a, b) : a);
    const lb = luminance(b);
    return (Math.max(la, lb) + 0.05) / (Math.min(la, lb) + 0.05);
  }
  const worst = (c, bgs) => Math.min(...bgs.map((bg) => contrast(c, bg)));

  function toHsl(c) {
    const max = Math.max(c.r, c.g, c.b);
    const min = Math.min(c.r, c.g, c.b);
    const l = (max + min) / 2;
    if (max === min) return [0, 0, l];
    const d = max - min;
    const s = l > 0.5 ? d / (2 - max - min) : d / (max + min);
    let hue = (c.r - c.g) / d + 4;
    if (max === c.r) hue = (c.g - c.b) / d + (c.g < c.b ? 6 : 0);
    else if (max === c.g) hue = (c.b - c.r) / d + 2;
    return [hue / 6, s, l];
  }
  function fromHsl(hue, s, l) {
    if (s === 0) return rgba(l, l, l, 1);
    const q = l < 0.5 ? l * (1 + s) : l + s - l * s;
    const p = 2 * l - q;
    const ch = (t) => {
      const u = t < 0 ? t + 1 : t > 1 ? t - 1 : t;
      if (u < 1 / 6) return p + (q - p) * 6 * u;
      if (u < 1 / 2) return q;
      if (u < 2 / 3) return p + (q - p) * (2 / 3 - u) * 6;
      return p;
    };
    return rgba(ch(hue + 1 / 3), ch(hue), ch(hue - 1 / 3), 1);
  }

  // Bisects t in [0, 1] for the least (or most, `last`) t where ok(t) holds.
  function bisect(ok, last) {
    let lo = 0;
    let hi = 1;
    for (let i = 0; i < 24; i++) {
      const mid = (lo + hi) / 2;
      if (ok(mid) !== Boolean(last)) hi = mid;
      else lo = mid;
    }
    return last ? lo : hi;
  }

  // `c` lightened (`up`) or darkened, hue kept, until it holds `ratio` on
  // every one of `bgs`; `c` itself when it already holds.
  function legibleOn(c, bgs, ratio, up) {
    if (worst(c, bgs) >= ratio) return c;
    const [hue, s, l] = toHsl(c);
    const end = up ? 1 : 0;
    if (worst(fromHsl(hue, s, end), bgs) < ratio) return fromHsl(hue, s, end);
    const t = bisect((k) => worst(fromHsl(hue, s, l + (end - l) * k), bgs) >= ratio);
    return fromHsl(hue, s, l + (end - l) * t);
  }

  // `from` moved toward `to` just far enough to stand `ratio` apart.
  function step(from, to, ratio) {
    if (contrast(to, from) < ratio) return mix(from, to, 1);
    return mix(from, to, bisect((t) => contrast(mix(from, to, t), from) >= ratio));
  }

  // `ink` moved toward `bg` as far as it can while holding `ratio` on `bgs`.
  function quieter(ink, bg, bgs, ratio) {
    if (worst(ink, bgs) < ratio) return ink;
    return mix(ink, bg, bisect((t) => worst(mix(ink, bg, t), bgs) >= ratio, true));
  }

  // Black or white, whichever reads better on `bg`; `preferred` when it holds 4.5:1.
  function inkOn(bg, preferred) {
    if (preferred && contrast(preferred, bg) >= 4.5) return preferred;
    const black = rgba(0, 0, 0, 1);
    const white = rgba(1, 1, 1, 1);
    return contrast(black, bg) >= contrast(white, bg) ? black : white;
  }

  window.IslaSite.Color = { rgba, parse, css, triplet, alpha, mix, contrast, worst, legibleOn, step, quieter, inkOn };
})();
