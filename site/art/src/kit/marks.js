// Brand kit for the artwork, part 2: the mark, the kerned wordmark and the horizontal lockup.
// Extends window.Isla from geometry.js. The SVG files in assets/img/logo/
// are the masters; this markup draws the same thing live in the artwork.
(function () {
  'use strict';

  const { f, L, tilePath, pillPath } = window.Isla;

  // Notch per drawing size (px): body w, height h; shoulder 9/32 of h unless
  // given; bottom radius h/2. 16 drops the shoulders, 32 keeps 1 px ones.
  const NOTCH = {
    16: { w: 10, h: 5, s: 0 },
    32: { w: 14, h: 8, s: 1 },
    48: { w: 20, h: 12 },
    64: { w: 28, h: 16 },
    100: { w: 42.5, h: 24 },
    128: { w: 54, h: 31 },
    256: { w: 108, h: 61 },
    512: { w: 218, h: 123 },
  };
  function notch(size) {
    const n = NOTCH[size] || { w: 0.425 * size, h: 0.24 * size };
    return { w: n.w, h: n.h, r: n.h / 2, s: n.s ?? (n.h * 9) / 32 };
  }
  // Which per-size drawing to use for a rendered size in px.
  const drawingFor = (px) => (px <= 20 ? 16 : px <= 40 ? 32 : px <= 56 ? 48 : 100);

  let uid = 0;
  // The resting mark drawn for `size` (a NOTCH key), rendered at o.px. With
  // o.mono, one color with the notch cut out; else the Laguna tile with the
  // black notch clipped to it.
  function markSVG(size, o = {}) {
    const id = 'im' + ++uid;
    const n = notch(size);
    const x = f(size / 2 - n.w / 2 - n.s);
    const tile = tilePath(size);
    const d = pillPath(n.w, n.h, n.r, n.s);
    const body = o.mono
      ? `<mask id="${id}m"><path d="${tile}" fill="#fff"/><path d="${d}" transform="translate(${x} 0)" fill="#000"/></mask>` +
        `<path d="${tile}" fill="${o.mono}" mask="url(#${id}m)"/>`
      : `<clipPath id="${id}c"><path d="${tile}"/></clipPath><path d="${tile}" fill="${L[500]}"/>` +
        `<g clip-path="url(#${id}c)"><path d="${d}" transform="translate(${x} 0)" fill="#000"/></g>`;
    const px = o.px || size;
    return `<svg xmlns="http://www.w3.org/2000/svg" class="mk" viewBox="0 0 ${size} ${size}" width="${px}" height="${px}" aria-hidden="true">${body}</svg>`;
  }

  // Heros Bold with the wordmark's pair kerning (see kit/tokens.css).
  const wordmarkHTML = () =>
    '<span class="wm" aria-label="Isla" role="img"><span aria-hidden="true">I</span><span class="k-s" aria-hidden="true">s</span>' +
    '<span class="k-l" aria-hidden="true">l</span><span class="k-a" aria-hidden="true">a</span></span>';

  // Horizontal lockup: mark (best drawing for m px) plus wordmark.
  const lockupH = (m, o = {}) =>
    `<span class="lockup-h${o.cls ? ' ' + o.cls : ''}" style="--m:${m}px">` +
    `${markSVG(m < 40 ? drawingFor(m) : 128, { px: m, mono: o.mono })}${wordmarkHTML()}</span>`;

  Object.assign(window.Isla, { NOTCH, notch, drawingFor, markSVG, wordmarkHTML, lockupH });
})();
