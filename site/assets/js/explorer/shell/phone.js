// The explorer on a phone: the map as a list with area chips and search, each feature then played full width with Back to the list.
(function () {
  'use strict';

  const { h } = window.Isla;
  const X = window.IslaExplorer;
  const F = window.IslaFeatures;
  const root = X.root;
  let built = null;
  let area = 'all';

  function row(f) {
    const tier = X.tierOf(f.id);
    const el = h('button', 'ex-prow', [
      h('span', 'ex-glyph ig', F.glyphs[f.glyph] || ''),
      h('span', 'ex-prow-text', [h('b', null, f.name), h('small', null, f.line)]),
      tier ? h('i', 'ex-tag ex-tag-' + tier, tier === 'try' ? 'Try' : 'Watch') : null,
    ]);
    el.type = 'button';
    el.dataset.id = f.id;
    el.dataset.area = f.area;
    el.addEventListener('click', () => {
      X.phone.hide();
      X.play(f.id, { from: 'list' });
      X.desk.screen.scrollIntoView({ block: 'start', behavior: 'smooth' });
    });
    return el;
  }

  function chip(id, title) {
    const b = h('button', 'ex-chip', title);
    b.type = 'button';
    b.dataset.area = id;
    b.setAttribute('aria-pressed', id === area ? 'true' : 'false');
    b.addEventListener('click', () => {
      area = id;
      built.chips.querySelectorAll('button').forEach((c) => c.setAttribute('aria-pressed', c === b ? 'true' : 'false'));
      filter();
    });
    return b;
  }

  function filter() {
    const q = built.input.value;
    let shown = 0;
    built.list.querySelectorAll('.ex-prow').forEach((r) => {
      const f = F.byId(r.dataset.id);
      r.hidden = !((area === 'all' || f.area === area) && F.matches(f, q));
      shown += r.hidden ? 0 : 1;
    });
    built.empty.hidden = shown > 0;
    built.empty.textContent = `Nothing matches "${q.trim()}". Try other words.`;
  }

  function build() {
    const input = h('input', 'ex-psearch');
    Object.assign(input, { type: 'search', placeholder: `Search ${F.all().length} features`, autocomplete: 'off' });
    input.setAttribute('aria-label', 'Search features');
    input.addEventListener('input', filter);
    const chips = h('div', 'ex-chips', [chip('all', 'All'), ...F.areas().map((a) => chip(a.id, a.title))]);
    const list = h('div', 'ex-plist', F.all().map(row));
    const empty = h('p', 'ex-map-empty', '');
    empty.hidden = true;
    const el = h('div', 'ex-phone', [input, chips, list, empty]);
    el.setAttribute('role', 'region');
    el.setAttribute('aria-label', 'Features');
    X.desk.screen.before(el);
    return { el, input, chips, list, empty };
  }

  X.phone = {
    show() {
      if (!built) built = build();
      X.stop();
      root.dataset.view = 'list';
      built.el.hidden = false;
      filter();
      // The list replaces the desk above the button that opened it: bring its
      // top (the search and area chips) into view, not the button's place.
      built.el.scrollIntoView({ block: 'start', behavior: 'instant' });
    },
    hide() {
      if (built) built.el.hidden = true;
    },
    // On a phone every play gets Back to the list before its own buttons.
    controls(ctl) {
      if (!X.desk.phone || root.dataset.view === 'idle' || ctl.querySelector('.ex-back')) return;
      const back = h('button', 'ex-btn ex-btn-plain ex-back', 'Back to the list');
      back.type = 'button';
      back.addEventListener('click', () => X.phone.show());
      ctl.prepend(back);
    },
  };
})();
