// The theming stage: Isla's Laguna and GNOME's accent swatches recolor the island and the graph.
(function () {
  'use strict';

  const { applyPalette } = window.Isla;
  const S = window.IslaSite;
  const { $, $$, now, today, TRACKS, stageIsland } = S;
  const { island, fit } = stageIsland('isla-theming', 420);
  island.define('expanded', { time: now(), date: today(), track: TRACKS.happen });
  island.show('expanded');
  fit();
  island.settle();
  // Laguna, Isla's own accent and the page's, first; then GNOME's accent
  // colors, which Adwaita dark hands to the palette file.
  const ACCENTS = [
    ['Laguna', '#49a2fe'],
    ['Blue', '#3584e4'],
    ['Teal', '#2190a4'],
    ['Green', '#3a944a'],
    ['Yellow', '#c88800'],
    ['Orange', '#ed5b00'],
    ['Red', '#e62d42'],
    ['Pink', '#d56199'],
    ['Purple', '#9141ac'],
    ['Slate', '#6f8396'],
  ];
  const box = $('#swatches');
  const readout = $('#swatch-readout');
  const pick = (i, focus) => {
    const [name, hex] = ACCENTS[i];
    const shown = applyPalette(hex);
    $$('.swatch', box).forEach((s, j) => {
      s.setAttribute('aria-checked', j === i ? 'true' : 'false');
      s.tabIndex = j === i ? 0 : -1;
      if (j === i && focus) s.focus();
    });
    readout.textContent =
      shown.toLowerCase() === hex.toLowerCase()
        ? `${name} ${hex} already holds 4.5:1 on black, so it is used as is.`
        : `${name} ${hex} is too dark on black. Isla lightens it to ${shown}.`;
    S.drawGraph();
  };
  ACCENTS.forEach(([name, hex], i) => {
    const b = document.createElement('button');
    b.type = 'button';
    b.className = 'swatch';
    b.setAttribute('role', 'radio');
    b.setAttribute('aria-label', name);
    b.style.setProperty('--c', hex);
    b.addEventListener('click', () => pick(i));
    b.addEventListener('keydown', (e) => {
      const d = e.key === 'ArrowRight' || e.key === 'ArrowDown' ? 1 : e.key === 'ArrowLeft' || e.key === 'ArrowUp' ? -1 : 0;
      if (!d) return;
      e.preventDefault();
      pick((i + d + ACCENTS.length) % ACCENTS.length, true);
    });
    box.append(b);
  });
  pick(0);
})();
