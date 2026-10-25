// ThemeSwatch: a theme in miniature for the themes demo's chips, its sheet, a raised block with an ink bar and an accent dot.
(function () {
  'use strict';

  const { h } = window.Isla;

  // 28 x 18; `colors` is [sheet, raised, ink, accent].
  function swatch(colors) {
    const s = h('span', 'i-set-swatch', [h('i', 'i-set-swatch-block', h('i', 'i-set-swatch-bar')), h('i', 'i-set-swatch-dot')]);
    s.setAttribute('aria-hidden', 'true');
    ['--sw-sheet', '--sw-raised', '--sw-ink', '--sw-accent'].forEach((k, i) => s.style.setProperty(k, colors[i]));
    return s;
  }
  window.IslaParts.themeSwatch = swatch;
})();
