// Turns a primary color into the island's accent, lightened until it holds contrast on black.
(function () {
  'use strict';

  function hexToRgb(hex) {
    const n = parseInt(hex.replace('#', ''), 16);
    return [(n >> 16) & 255, (n >> 8) & 255, n & 255];
  }
  function luminance(rgb) {
    const lin = (c) => {
      const v = c / 255;
      return v <= 0.03928 ? v / 12.92 : Math.pow((v + 0.055) / 1.055, 2.4);
    };
    return 0.2126 * lin(rgb[0]) + 0.7152 * lin(rgb[1]) + 0.0722 * lin(rgb[2]);
  }
  function rgbToHsl([r, g, b]) {
    r /= 255; g /= 255; b /= 255;
    const max = Math.max(r, g, b), min = Math.min(r, g, b);
    let h = 0, s = 0;
    const l = (max + min) / 2;
    if (max !== min) {
      const d = max - min;
      s = l > 0.5 ? d / (2 - max - min) : d / (max + min);
      if (max === r) h = (g - b) / d + (g < b ? 6 : 0);
      else if (max === g) h = (b - r) / d + 2;
      else h = (r - g) / d + 4;
      h /= 6;
    }
    return [h, s, l];
  }
  function hslToRgb([h, s, l]) {
    if (s === 0) return [l * 255, l * 255, l * 255].map(Math.round);
    const q = l < 0.5 ? l * (1 + s) : l + s - l * s;
    const p = 2 * l - q;
    const f = (t) => {
      if (t < 0) t += 1;
      if (t > 1) t -= 1;
      if (t < 1 / 6) return p + (q - p) * 6 * t;
      if (t < 1 / 2) return q;
      if (t < 2 / 3) return p + (q - p) * (2 / 3 - t) * 6;
      return p;
    };
    return [f(h + 1 / 3), f(h), f(h - 1 / 3)].map((v) => Math.round(v * 255));
  }
  const toHex = (rgb) => '#' + rgb.map((v) => v.toString(16).padStart(2, '0')).join('');

  // Theme.qml legible(): lighten until the accent holds 4.5:1 against black.
  function legible(hex) {
    let rgb = hexToRgb(hex);
    for (let i = 0; i < 12 && luminance(rgb) < 0.18; i++) {
      const [h, s, l] = rgbToHsl(rgb);
      rgb = hslToRgb([h, s, Math.min(1, l + 0.06)]);
    }
    return toHex(rgb);
  }

  // Text on the accent: dark above luminance 0.179, where black and white
  // tie, as Abyss (the brand's on_primary) when it holds 4.5:1, else black.
  const ABYSS = '#031020';
  function onAccent(rgb) {
    const l = luminance(rgb);
    if (l <= 0.179) return '#ffffff';
    return (l + 0.05) / (luminance(hexToRgb(ABYSS)) + 0.05) >= 4.5 ? ABYSS : '#000000';
  }

  function applyPalette(primary, root) {
    const target = root || document.documentElement;
    const accent = legible(primary);
    const [r, g, b] = hexToRgb(accent);
    target.style.setProperty('--accent', accent);
    target.style.setProperty('--accent-rgb', `${r}, ${g}, ${b}`);
    target.style.setProperty('--on-accent', onAccent([r, g, b]));
    return accent;
  }

  Object.assign(window.Isla, { legible, applyPalette });
})();
