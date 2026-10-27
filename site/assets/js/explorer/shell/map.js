// The Features map over the dimmed desk, built from the shell's registry: its areas in four columns, search, arrows, Enter to play and Esc to close.
(function () {
  'use strict';

  const { h } = window.Isla;
  const { $ } = window.IslaSite;
  const X = window.IslaExplorer;
  const F = window.IslaFeatures;

  // New: what landed on the registry's newest day. Isla marks what landed
  // since your last look at Features; a page has no last look to compare.
  const isNew = (f) => f.added === F.newest();

  const button = $('#ex-map');
  let built = null;
  let cursor = -1;

  function tag(id) {
    const tier = X.tierOf(id);
    if (!tier) return null;
    return h('i', 'ex-tag ex-tag-' + tier, tier === 'try' ? 'Try' : 'Watch');
  }

  function row(f) {
    const caps = F.keycaps(f);
    const keys = caps.length ? caps.map((c) => h('kbd', null, c)) : f.hint ? [h('span', 'ex-hint', f.hint)] : [];
    const name = h('span', 'ex-row-name', [h('span', 'ex-row-text', f.name), isNew(f) ? h('i', 'ex-dot', '') : null, tag(f.id)]);
    const el = h('div', 'ex-row', [name, h('span', 'ex-row-keys', keys)]);
    el.id = 'ex-row-' + f.id;
    el.setAttribute('role', 'option');
    el.dataset.id = f.id;
    el.title = f.line;
    el.addEventListener('click', () => pick(f.id));
    return el;
  }

  function columns() {
    const areas = Object.fromEntries(F.areas().map((a) => [a.id, a.title]));
    return F.columns().map((ids) =>
      h(
        'div',
        'ex-col',
        ids.map((area) => h('div', 'ex-group', [h('h4', null, areas[area]), ...F.all().filter((f) => f.area === area).map(row)]))
      )
    );
  }

  function build() {
    const all = F.all();
    const counts = { try: 0, watch: 0 };
    all.forEach((f) => X.tierOf(f.id) && counts[X.tierOf(f.id)]++);
    const total = `${all.length} features from Isla's own map: ${counts.try} to try, ${counts.watch} to watch`;
    const count = h('span', 'ex-map-count', total);
    const input = h('input', 'ex-map-search');
    Object.assign(input, { type: 'search', placeholder: 'Type to search', autocomplete: 'off', spellcheck: false });
    input.setAttribute('aria-label', 'Search features');
    input.setAttribute('role', 'combobox');
    input.setAttribute('aria-controls', 'ex-map-list');
    input.setAttribute('aria-expanded', 'true');
    const list = h('div', 'ex-cols', columns());
    list.id = 'ex-map-list';
    list.setAttribute('role', 'listbox');
    const empty = h('p', 'ex-map-empty', '');
    empty.hidden = true;
    const head = h('div', 'ex-map-head', [h('span', 'ex-glyph ig', F.glyphs.compassOutline || ''), h('div', null, [h('b', null, 'Features'), count]), input]);
    const legend = h('div', 'ex-map-foot', [
      h('span', null, [h('i', 'ex-tag ex-tag-try', 'Try'), 'plays for real']),
      h('span', null, [h('i', 'ex-tag ex-tag-watch', 'Watch'), 'a short preview']),
      h('span', null, 'No tag: its line and keys'),
      h('span', 'ex-map-keys', 'Enter plays, Esc closes'),
    ]);
    const panel = h('div', 'ex-map', [head, list, empty, legend]);
    panel.setAttribute('role', 'dialog');
    panel.setAttribute('aria-label', 'Features');
    const scrim = h('div', 'ex-scrim');
    scrim.addEventListener('click', () => X.map.close());
    input.addEventListener('input', () => filter(input.value));
    input.addEventListener('keydown', keys);
    return { scrim, panel, input, list, empty, count, total };
  }

  const rows = () => Array.from(built.list.querySelectorAll('.ex-row:not([hidden])'));

  function move(to) {
    const all = rows();
    all.forEach((r) => r.classList.remove('is-cursor'));
    if (!all.length) return built.input.removeAttribute('aria-activedescendant');
    cursor = Math.max(0, Math.min(all.length - 1, to));
    all[cursor].classList.add('is-cursor');
    all[cursor].scrollIntoView({ block: 'nearest' });
    built.input.setAttribute('aria-activedescendant', all[cursor].id);
  }

  function filter(q) {
    let shown = 0;
    F.all().forEach((f) => {
      const hit = F.matches(f, q);
      $('#ex-row-' + f.id, built.list).hidden = !hit;
      shown += hit ? 1 : 0;
    });
    built.list.querySelectorAll('.ex-group').forEach((g) => (g.hidden = !g.querySelector('.ex-row:not([hidden])')));
    const total = F.all().length;
    built.count.textContent = q.trim() ? `${shown} of ${total} features match` : built.total;
    built.empty.hidden = shown > 0;
    built.empty.textContent = shown ? '' : `Nothing matches "${q.trim()}". Try other words.`;
    move(0);
  }

  function keys(e) {
    const all = rows();
    const go = { ArrowDown: cursor + 1, ArrowUp: cursor - 1, Home: 0, End: all.length - 1 }[e.key];
    if (go !== undefined) {
      e.preventDefault();
      return move(go);
    }
    if (e.key === 'Enter' && all[cursor]) {
      e.preventDefault();
      pick(all[cursor].dataset.id);
    } else if (e.key === 'Escape') {
      e.preventDefault();
      X.map.close(true);
    }
  }

  function pick(id) {
    X.map.close();
    X.play(id, { from: 'map' });
  }

  X.map = {
    get open() {
      return !!built && built.panel.isConnected;
    },
    show(focusFirst) {
      if (!built) built = build();
      if (this.open) return built.input.focus({ preventScroll: true });
      X.desk.over.append(built.scrim, built.panel);
      button.setAttribute('aria-expanded', 'true');
      built.input.value = '';
      filter('');
      if (focusFirst !== false) built.input.focus({ preventScroll: true });
    },
    close(refocus) {
      if (!this.open) return;
      built.scrim.remove();
      built.panel.remove();
      button.setAttribute('aria-expanded', 'false');
      if (refocus) button.focus({ preventScroll: true });
    },
    toggle() {
      return this.open ? this.close(true) : this.show();
    },
    // Types `q` into the search, as the tour's reel does.
    search(q) {
      this.show(false);
      built.input.value = q;
      filter(q);
    },
  };

  // Features itself is tier A: the map (the list on a phone). Its reel opens
  // it, searches the way a visitor would, and closes it again.
  X.view('features', (ctx) => (ctx.onEnd(() => X.map.close()), X.desk.phone ? X.phone.show() : X.map.show()), {
    watch: [
      (ctx) => (ctx.onEnd(() => X.map.close()), X.map.show(false), ctx.say('Every feature Isla has, in its seven areas, each with its keys.'), 2200),
      (ctx) => (X.map.search('screen'), ctx.say('Type to search: names, lines and the words Isla knows them by.'), 2400),
      () => (X.map.close(), 300),
    ],
  });
})();
