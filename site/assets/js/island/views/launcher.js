// The app launcher: a search field over open and installed apps with a springing highlight.
(function () {
  'use strict';

  const { Views, Spring, Ticker, h, glyph, rv } = window.Isla;

  // With nothing typed only open apps are listed; otherwise name prefix
  // matches first, then open apps.
  function searchApps(apps, q) {
    const query = q.trim().toLowerCase();
    if (!query) return apps.filter((a) => a.open);
    return apps
      .filter((a) => (a.name + ' ' + (a.comment || '')).toLowerCase().includes(query))
      .sort((a, b) => {
        const pa = a.name.toLowerCase().startsWith(query) ? 0 : 1;
        const pb = b.name.toLowerCase().startsWith(query) ? 0 : 1;
        return pa - pb || (b.open ? 1 : 0) - (a.open ? 1 : 0);
      });
  }

  function searchField(d) {
    const input = h('input', 'i-l-input');
    input.type = 'text';
    input.placeholder = d.placeholder || 'Search apps';
    input.setAttribute('aria-label', d.label || 'Search apps');
    input.autocomplete = 'off';
    input.spellcheck = false;
    if (!d.interactive) {
      input.tabIndex = -1;
      input.readOnly = true;
    }
    return input;
  }

  // One 46 px result row; interactive rows select on hover and open on click.
  function resultRow(d, app, i, select, api) {
    const row = h('div', 'i-l-row' + (app.open ? ' is-open' : ''), [
      h('span', 'i-l-dot'),
      h('span', 'i-l-icon', glyph(app.icon || 'window')),
      h('b', null, app.name),
      app.comment ? h('span', 'i-l-comment', app.comment) : null,
      h('span', 'i-l-action', [app.open ? d.switchLabel || 'Switch to window' : d.openLabel || 'Open', glyph('enter')]),
    ]);
    row.setAttribute('role', 'option');
    row.querySelector('.i-l-icon').style.setProperty('--tone', app.tone || '#333');
    if (d.interactive) {
      row.addEventListener('mouseenter', () => select(i));
      row.addEventListener('click', (e) => {
        e.stopPropagation();
        select(i);
        api.pick();
      });
    }
    return row;
  }

  // Typing filters, arrows and Tab move, Enter opens, Esc dismisses.
  function launcherKeys(d, input, state, api, render) {
    input.addEventListener('input', () => {
      state.query = input.value;
      state.selected = 0;
      render();
    });
    input.addEventListener('keydown', (e) => {
      if (e.key === 'ArrowDown' || (e.key === 'Tab' && !e.shiftKey)) {
        e.preventDefault();
        api.move(1);
      } else if (e.key === 'ArrowUp' || (e.key === 'Tab' && e.shiftKey)) {
        e.preventDefault();
        api.move(-1);
      } else if (e.key === 'Enter') {
        e.preventDefault();
        api.pick();
      } else if (e.key === 'Escape') {
        e.preventDefault();
        if (d.onDismiss) d.onDismiss();
      }
    });
  }

  // LauncherView.qml: 580 wide, radius 28, 56 px search, 46 px rows. With
  // nothing typed only open apps are listed, so it doubles as a switcher.
  Views.launcher = (d) => {
    const apps = d.apps || [];
    const input = searchField(d);
    const search = rv(h('div', 'i-l-search', [glyph('magnify', 'i-dim'), input]), 60, '0.98');
    const list = h('div', 'i-l-list');
    list.setAttribute('role', 'listbox');
    const highlight = h('span', 'i-l-highlight');
    const empty = h('p', 'i-l-empty');
    const listWrap = rv(h('div', 'i-l-listwrap', [highlight, list, empty]), 90, '0.98');
    const view = h('div', 'i-view-inner i-launcher', [search, listWrap]);
    const sel = new Spring(0, 0.3, 0.82, 0.05);
    const state = { results: [], selected: 0, query: '' };
    let onResize = null;

    const paintSel = () => {
      highlight.style.transform = `translateY(${sel.value}px)`;
    };
    const select = (i, instant) => {
      state.selected = i;
      sel.set(i * 46);
      if (instant) sel.snap();
      Array.from(list.children).forEach((row, j) => {
        row.classList.toggle('is-current', j === i);
        row.setAttribute('aria-selected', j === i ? 'true' : 'false');
      });
      if (sel.moving) {
        Ticker.add((dt) => {
          sel.step(dt);
          paintSel();
          return sel.moving;
        });
      } else paintSel();
    };
    const render = () => {
      state.results = searchApps(apps, state.query).slice(0, d.maxRows || 6);
      list.replaceChildren(...state.results.map((app, i) => resultRow(d, app, i, select, api)));
      const q = state.query.trim();
      empty.textContent = q && !state.results.length ? `No apps match “${q}”` : '';
      view.classList.toggle('is-empty', !!(q && !state.results.length));
      view.classList.toggle('has-rows', state.results.length > 0);
      select(Math.min(state.selected, Math.max(0, state.results.length - 1)), true);
      if (onResize) onResize();
    };

    const api = {
      el: view,
      w: 580,
      radius: 28,
      input,
      setQuery(q) {
        state.query = q;
        input.value = q;
        state.selected = 0;
        render();
      },
      move(delta) {
        if (!state.results.length) return;
        select((state.selected + delta + state.results.length) % state.results.length);
      },
      select,
      pick() {
        const app = state.results[state.selected];
        if (app && d.onPick) d.onPick(app);
      },
      set onResize(fn) {
        onResize = fn;
      },
    };

    if (d.interactive) launcherKeys(d, input, state, api, render);
    state.query = d.query || '';
    input.value = state.query;
    render();
    return api;
  };
})();
