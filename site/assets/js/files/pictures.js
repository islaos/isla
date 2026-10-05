// Pictures: drawn thumbnails, scenes for photos and videos, paper for documents.
(function () {
  'use strict';

  const { glyph, h } = window.Isla;
  const { K } = window.IslaFiles;

  // Drawn thumbnails: little scenes for photos and videos, paper for
  // documents, the kind's glyph for the rest.
  function scene(name) {
    const s = h('span', 'pic pic-' + name);
    const parts = { sea: 4, ferry: 4, peaks: 3, night: 6, garden: 3, tram: 3, tiles: 0, kitchen: 5, hall: 4, paint: 4, plan: 4, shot: 4, toast: 4 };
    for (let i = 0; i < (parts[name] || 0); i++) s.append(h('i'));
    s.setAttribute('aria-hidden', 'true');
    return s;
  }
  function paper(kind) {
    const p = h('span', 'paper paper-' + kind, [h('i', 'paper-head'), h('i', 'paper-lines')]);
    if (kind === 'pdf') p.append(h('b', 'paper-tag', 'PDF'));
    if (kind === 'sheet') p.append(h('b', 'paper-tag is-sheet', 'SHEET'));
    p.setAttribute('aria-hidden', 'true');
    return p;
  }
  function kindTile(entry) {
    const t = h('span', 'kindtile', glyph(K(entry).g));
    t.style.color = K(entry).tint;
    t.setAttribute('aria-hidden', 'true');
    return t;
  }
  function thumb(entry) {
    if (entry.scene) {
      const s = scene(entry.scene);
      if (entry.kind === 'video') s.append(h('b', 'pic-dur', [glyph('play'), entry.dur]));
      return s;
    }
    if (['pdf', 'text', 'sheet', 'doc'].includes(entry.kind)) return paper(entry.kind);
    return kindTile(entry);
  }

  Object.assign(window.IslaFiles, { scene, paper, kindTile, thumb });
})();
