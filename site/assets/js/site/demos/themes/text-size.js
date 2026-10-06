// The Text size setting on the demo island: every text's font size and line height times a factor, glyphs kept.
(function () {
  'use strict';

  // Theme.fs(px): type grows with the text size, icons (Glyph.qml) and
  // album art keep their em box. A row the larger type no longer fits in
  // grows to it, as a QML row sized by its text does. `touched` keeps each
  // element's own inline sizes to put back.
  const touched = new WeakMap();
  const SIZES = ['fontSize', 'lineHeight', 'height', 'minHeight'];

  function restore(els) {
    els.forEach((el) => {
      if (!touched.has(el)) return;
      const own = touched.get(el);
      SIZES.forEach((k, i) => (el.style[k] = own[i]));
      touched.delete(el);
    });
  }

  // Deepest first, so a row grows after the text inside it has.
  function grow(els) {
    els
      .slice()
      .reverse()
      .forEach((el) => {
        if (el.scrollHeight <= el.clientHeight + 1 || getComputedStyle(el).overflowY !== 'visible') return;
        el.style.minHeight = el.clientHeight + 'px';
        el.style.height = 'auto';
      });
  }

  // Scales the text in `root` by `k`. Sizes are read with the previous
  // scaling undone first, so calling it again never compounds.
  function scaleText(root, k) {
    const els = [root, ...root.querySelectorAll('*')].filter((el) => !(el instanceof SVGElement) && !el.closest('.i-art'));
    restore(els);
    if (k === 1) return;
    const base = els.map((el) => {
      const cs = getComputedStyle(el);
      return [parseFloat(cs.fontSize), cs.lineHeight.endsWith('px') ? parseFloat(cs.lineHeight) : 0];
    });
    els.forEach((el, i) => {
      const [size, line] = base[i];
      const f = el.classList.contains('ig') ? 1 : k;
      touched.set(el, SIZES.map((key) => el.style[key]));
      el.style.fontSize = (size * f).toFixed(2) + 'px';
      if (line) el.style.lineHeight = (line * f).toFixed(2) + 'px';
    });
    grow(els.filter((el) => el !== root && !el.classList.contains('ig')));
  }

  window.IslaSite.scaleText = scaleText;
})();
