// The features as launcher results, filtered as you type; the keys are Isla's real shortcuts.
// Runs after island.js (window.Respiro).
(function () {
  'use strict';

  const { $, g, keysHTML, esc } = window.Respiro;

  const T = window.I18N.t;
  // [glyph, id of the strings, keys]
  const FEATS = [
    ['glance', 'glances', []],
    ['bell', 'notifications', []],
    ['panel', 'panel', ['Super', 'I']],
    ['screens', 'screens', ['Super', 'Space']],
    ['note', 'spotify', ['Super', 'S']],
    ['chat', 'chat', ['Super', 'A', '/', 'Super', 'W']],
    ['cal', 'calendar', ['Super', 'Shift', 'C']],
    ['folder', 'files', ['Super', 'E']],
    ['shot', 'capture', ['Print']],
    ['wall', 'wallpapers', ['Super', 'Shift', 'W']],
    ['toggles', 'control', ['Super', 'C']],
  ].map(([ic, id, k]) => [ic, T(`feat.${id}.t`), T(`feat.${id}.d`), k]);
  function hl(text, q) {
    if (!q) return esc(text);
    const i = text.toLowerCase().indexOf(q);
    return i < 0
      ? esc(text)
      : esc(text.slice(0, i)) + '<mark>' + esc(text.slice(i, i + q.length)) + '</mark>' + esc(text.slice(i + q.length));
  }
  function buildFeats() {
    const list = $('#flist');
    const inp = $('#fq');
    const empty = $('#fempty');
    const count = $('#fcount');
    const render = () => {
      const q = inp.value.trim().toLowerCase();
      const hits = FEATS.filter(([, t, d, k]) => !q || (t + ' ' + d + ' ' + k.join(' ')).toLowerCase().includes(q));
      list.innerHTML = hits
        .map(
          ([ic, t, d, k]) =>
            `<li><span class="gi">${g(ic)}</span><span class="tx"><b>${hl(t, q)}</b><span>${hl(d, q)}</span></span><span class="ks">${keysHTML(k)}</span></li>`
        )
        .join('');
      count.textContent = q ? T('feat.of', { n: hits.length, m: FEATS.length }) : T('feat.count', { n: FEATS.length });
      empty.hidden = hits.length > 0;
      if (!hits.length) empty.innerHTML = T('feat.empty', { q: `<b>${esc(inp.value.trim())}</b>` });
    };
    inp.addEventListener('input', render);
    inp.addEventListener('keydown', (e) => {
      if (e.key === 'Escape') {
        inp.value = '';
        render();
      }
    });
    render();
  }

  buildFeats();
})();
