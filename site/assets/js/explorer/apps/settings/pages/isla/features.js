// Settings, Features: every Isla feature by area with its line and keys, the newest first, a search that filters them in place, and a click that opens one (apps/settings/pages/features/).
(function () {
  'use strict';

  const { h } = window.Isla;
  const P = window.IslaParts;
  const st = P.st;

  // What landed in the last week of the registry: "New since you last
  // looked" on a first look.
  function fresh(F) {
    const newest = new Date(F.newest() + 'T00:00:00Z').getTime();
    return F.all().filter((e) => newest - new Date(e.added + 'T00:00:00Z').getTime() <= 7 * 864e5);
  }

  // A feature opens where it lives: its section here, its app, or the desk
  // plays it.
  function open(c, entry) {
    const page = P.stFrame.pageOfFeature(entry.id);
    if (page === 'features') return;
    if (page) c.go(page);
    else if (window.IslaApps && window.IslaApps.byId[entry.id]) c.emit({ type: 'open-app', id: entry.id });
    else c.emit({ type: 'feature', id: entry.id });
  }

  // FeatureRow.qml: a compact row, New while it is new, then its keycaps
  // (or the words that stand for them).
  function featureRow(c, F, entry, isNew) {
    const caps = F.keycaps(entry);
    const end = [];
    if (isNew) end.push(h('b', 'st-new', 'New'));
    if (caps.length) end.push(h('span', 'st-caps', caps.map((k) => st.keycap(k))));
    else if (entry.hint) end.push(h('span', 'st-row-trailtext', entry.hint));
    const r = st.row({ glyph: entry.glyph, tone: 'dim', title: entry.name, sub: entry.line, compact: true, end, onClick: () => open(c, entry) });
    r.dataset.id = entry.id;
    return r;
  }

  window.IslaParts.stPages.features = (c) => {
    const F = window.IslaFeatures;
    if (!F) return st.page([st.group(st.hint('The feature list did not load. Reload the page to see it.', 'danger'))]);
    const recent = fresh(F);
    const blocks = [{ id: 'new', title: 'New since you last looked', rows: recent }].concat(F.areas().map((a) => ({ id: a.id, title: a.title, rows: F.all().filter((e) => e.area === a.id) })));
    const total = F.all().length;
    const groups = blocks.map((b) => {
      const rows = b.rows.map((e) => ({ e, el: featureRow(c, F, e, recent.includes(e)) }));
      const el = st.group([st.caption(b.title), ...rows.map((r) => r.el)]);
      return { b, rows, el };
    });
    const count = h('span', 'st-count');
    const empty = st.group(st.hint(''));
    // A search only hides what it leaves out; the New group hides while
    // searching.
    function filter(q) {
      c.s.query = q;
      let shown = 0;
      for (const grp of groups) {
        let lit = 0;
        for (const r of grp.rows) {
          r.el.hidden = grp.b.id === 'new' ? q !== '' : q !== '' && !F.matches(r.e, q);
          if (!r.el.hidden && grp.b.id !== 'new') lit += 1;
        }
        grp.el.hidden = grp.b.id === 'new' ? q !== '' || !grp.rows.length : lit === 0;
        shown += lit;
      }
      count.textContent = q === '' ? total + ' features' : shown + ' of ' + total;
      empty.firstChild.textContent = 'No feature matches "' + q.trim() + '".';
      empty.hidden = shown > 0;
    }
    const find = st.field({ glyph: 'magnify', label: 'Search features', placeholder: 'Search features', value: c.s.query, key: 'find', onInput: (v) => filter(v) });
    const search = h('div', 'st-find', [find.el, count]);
    const page = st.page([search, empty, ...groups.map((g) => g.el)]);
    filter(c.s.query || '');
    // The field takes the keyboard, unless the sidebar's keys walked here.
    setTimeout(() => {
      const at = document.activeElement;
      if (!(at && at.closest && at.closest('.st-side'))) find.input.focus({ preventScroll: true });
    }, 0);
    return page;
  };
})();
