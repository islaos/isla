// Search results for the Desk: hits grouped by kind of match, and one row per hit with the match marked.
(function () {
  'use strict';

  const FX = window.IslaFiles;
  const { glyph, h } = window.Isla;
  const { K, Store, parentLabel, scene, tidy } = FX;

  // Names (and, with Inside files, contents) under the search root,
  // grouped as Best match, Folders, Files and Inside files.
  function nameGroups(s, ql) {
    const groups = [];
    const root = s.scope === 'home' ? '~' : s.root;
    const all = Array.from(Store.index.values()).filter((n) => n.path.startsWith(root + '/'));
    const score = (n) => {
      const name = n.name.toLowerCase();
      if (name.startsWith(ql)) return 0;
      if (new RegExp('[\\s_\\-.]' + ql.replace(/[.*+?^${}()|[\]\\]/g, '\\$&')).test(name)) return 1;
      return name.includes(ql) ? 2 : -1;
    };
    const named = all.filter((n) => score(n) >= 0).sort((a, b) => score(a) - score(b) || b.t - a.t);
    const best = named.length && score(named[0]) === 0 ? [named[0]] : [];
    const rest = named.filter((n) => !best.includes(n));
    if (best.length) groups.push(['Best match', best.map((n) => ({ node: n }))]);
    const folders = rest.filter((n) => n.dir);
    const files = rest.filter((n) => !n.dir);
    if (folders.length) groups.push(['Folders', folders.map((n) => ({ node: n }))]);
    if (files.length) groups.push(['Files', files.map((n) => ({ node: n }))]);
    if (s.inside) {
      const inside = [];
      all.forEach((n) => {
        (n.lines || []).forEach((line, i) => {
          if (line.toLowerCase().includes(ql)) inside.push({ node: n, line, at: i + 1 });
        });
      });
      if (inside.length) groups.push(['Inside files', inside]);
    }
    return groups;
  }

  // The groups for query `q`: Recent when empty, folders to go to when it
  // starts a path, else the name and content matches.
  function searchGroups(s, q) {
    const ql = q.toLowerCase();
    if (!q) return [['Recent', Store.recent().slice(0, 8).map((n) => ({ node: n }))]];
    if (q.startsWith('~') || q.startsWith('/')) {
      const dirs = Array.from(Store.index.values()).filter((n) => n.dir && n.path.toLowerCase().startsWith(ql.replace(/\/$/, '')) && n.path.startsWith('~'));
      return [['Go to', dirs.slice(0, 8).map((n) => ({ node: n, path: true }))]];
    }
    return nameGroups(s, ql);
  }

  // Marks the first match of `q` in a text.
  function marker(q) {
    const ql = q.toLowerCase();
    return (text) => {
      if (!ql) return text;
      const i = text.toLowerCase().indexOf(ql);
      if (i < 0) return text;
      return [text.slice(0, i), h('mark', null, text.slice(i, i + q.length)), text.slice(i + q.length)];
    };
  }

  // Hit `i` of search `s`; `on.hover(i)` and `on.pick(i)` follow the pointer.
  function searchRow(s, hit, i, lit, on) {
    const node = hit.node;
    const k = K(node);
    const icon = h('span', 'fd-sicon', node.scene ? scene(node.scene) : glyph(k.g));
    if (!node.scene) icon.style.color = k.tint;
    const row = h('div', 'fd-shit' + (i === s.active ? ' is-active' : ''), [
      icon,
      h('span', 'fd-stext', [
        h('span', 'fd-sline1', [h('b', null, hit.path ? tidy(node.path) : lit(node.name)), hit.path ? null : h('span', 'fd-swhere', parentLabel(node))]),
        hit.line !== undefined ? h('span', 'fd-sline2', [h('span', 'fd-sat', 'line ' + hit.at)].concat(lit(hit.line.replace(/^- /, '')))) : null,
      ]),
      h('span', 'fd-swhen', i === s.active ? [hit.path ? 'Go' : node.dir ? 'Open' : 'Show', glyph('enter')] : node.when),
    ]);
    row.id = s.results.id + '-' + i;
    row.setAttribute('role', 'option');
    row.setAttribute('aria-selected', i === s.active ? 'true' : 'false');
    row.addEventListener('pointermove', () => on.hover(i));
    row.addEventListener('click', (e) => {
      e.stopPropagation();
      on.pick(i);
    });
    return row;
  }

  Object.assign(FX, { searchGroups, searchMarker: marker, searchRow });
})();
