// The Desk's search panel: opened by typing, scoped by chips, walked with the keys, with its own Quick Look.
(function () {
  'use strict';

  const FX = window.IslaFiles;
  const { glyph, h } = window.Isla;
  const { button, ensureVisible, keycaps, nameOfPath, nextId, quickLook, tidy } = FX;

  FX.deskSearch = (desk) => {
    const { state, el, say, searchHost } = desk;

    function searchInput(s) {
      s.input.addEventListener('input', () => {
        s.query = s.input.value;
        s.active = 0;
        s.inList = false;
        runSearch();
      });
      s.input.addEventListener('keydown', (e) => searchKey(e));
    }
    // SearchPanel.qml: typing anywhere in Files opens it. Names (and, with
    // Inside files, contents) from this folder or all of Home, grouped as
    // Best match, Folders, Files and Inside files. ~ or / starts a path.
    function openSearch(text, focus) {
      if (state.scanning) desk.closeScan(false);
      if (!state.search) {
        const input = h('input', 'fd-sinput');
        input.type = 'text';
        input.spellcheck = false;
        input.autocomplete = 'off';
        input.setAttribute('role', 'combobox');
        input.setAttribute('aria-expanded', 'true');
        const results = h('div', 'fd-sresults');
        results.setAttribute('role', 'listbox');
        results.id = nextId('fd-sres');
        input.setAttribute('aria-controls', results.id);
        const chips = h('div', 'fd-schips');
        const s = { input, results, chips, query: '', scope: desk.isVirtual() ? 'home' : 'folder', inside: false, hits: [], active: 0, inList: false, root: desk.isVirtual() ? '~' : state.path };
        state.search = s;
        searchHost.replaceChildren(
          h('div', 'fd-search', [h('div', 'fd-sfield', [glyph('magnify', 'fd-sfield-g'), input, keycaps(['Esc'], 'Close')]), chips, results])
        );
        searchInput(s);
      }
      const s = state.search;
      s.input.value = text;
      s.query = text;
      s.active = 0;
      desk.render();
      runSearch();
      if (focus !== false) s.input.focus({ preventScroll: true });
      const len = s.input.value.length;
      s.input.setSelectionRange(len, len);
    }
    function closeSearch(focus) {
      if (!state.search) return;
      state.search = null;
      searchHost.replaceChildren();
      desk.render();
      if (focus) desk.refocus();
    }
    function chipsFor(s) {
      const chip = (label, on, run, g) => {
        const b = button('fd-chip' + (on ? ' is-on' : ''), [g ? glyph(g) : null, label], null, () => {
          run();
          runSearch();
          s.input.focus({ preventScroll: true });
        });
        b.setAttribute('aria-pressed', on ? 'true' : 'false');
        return b;
      };
      const here = nameOfPath(s.root);
      s.chips.replaceChildren(
        chip('In ' + (s.root === '~' ? 'Home' : here), s.scope === 'folder', () => (s.scope = 'folder'), 'folder'),
        s.root !== '~' ? chip('All of Home', s.scope === 'home', () => (s.scope = 'home'), 'home') : null,
        chip('Inside files', s.inside, () => (s.inside = !s.inside), 'f_text')
      );
    }
    function runSearch() {
      const s = state.search;
      if (!s) return;
      chipsFor(s);
      s.input.placeholder = 'Find files and folders in ' + (s.scope === 'home' || s.root === '~' ? 'Home' : nameOfPath(s.root));
      const q = s.query.trim();
      const groups = FX.searchGroups(s, q);
      s.hits = groups.flatMap(([, hits]) => hits);
      s.active = Math.min(s.active, Math.max(0, s.hits.length - 1));
      const lit = FX.searchMarker(q);
      const on = {
        hover: (i) => {
          if (s.active !== i) {
            s.active = i;
            runSearch();
          }
        },
        pick: (i) => {
          s.active = i;
          pickHit();
        },
      };
      let n = 0;
      s.results.replaceChildren(...groups.flatMap(([title, hits]) => [h('span', 'fd-sgroup', title), ...hits.map((hit) => FX.searchRow(s, hit, n++, lit, on))]));
      if (!s.hits.length) s.results.append(h('p', 'fd-snone', q.startsWith('~') ? 'No folder matches this path' : `Nothing called “${q}” here.${s.inside ? '' : ' Inside files also looks in the text.'}`));
      s.input.setAttribute('aria-activedescendant', s.hits.length ? s.results.id + '-' + s.active : '');
      const act = s.results.querySelector('.is-active');
      if (act) ensureVisible(s.results, act);
    }
    function pickHit() {
      const s = state.search;
      const hit = s.hits[s.active];
      if (!hit) return;
      const node = hit.node;
      if (node.dir) {
        closeSearch(false);
        desk.navigate(node.path);
        desk.refocus();
        return;
      }
      closeSearch(false);
      desk.navigate(node.parent.path, { select: [node.path], quiet: true });
      desk.refocus();
      say(`Showing ${node.name} in ${node.parent.name}${hit.line ? ', found on line ' + hit.at : ''}.`);
    }
    function searchKey(e) {
      const s = state.search;
      if (e.key === 'ArrowDown' || e.key === 'ArrowUp') {
        e.preventDefault();
        if (!s.hits.length) return;
        s.active = (s.active + (e.key === 'ArrowDown' ? 1 : -1) + s.hits.length) % s.hits.length;
        s.inList = true;
        runSearch();
      } else if (e.key === 'Enter') {
        e.preventDefault();
        pickHit();
      } else if (e.key === 'Tab' && s.query.trim().startsWith('~') && s.hits.length) {
        e.preventDefault();
        s.input.value = s.query = tidy(s.hits[s.active].node.path) + '/';
        runSearch();
      } else if (e.key === ' ' && s.inList && s.hits[s.active]) {
        e.preventDefault();
        const nodes = s.hits.map((x) => x.node);
        searchLook.open(nodes, s.active);
      } else if (e.key === 'Escape') {
        e.preventDefault();
        e.stopPropagation();
        closeSearch(true);
      }
      e.stopPropagation();
    }
    const searchLook = quickLook(el, {
      arrows: 'vertical',
      onMove: (_, i) => {
        if (state.search) {
          state.search.active = i;
          runSearch();
        }
      },
      onClose: () => state.search && state.search.input.focus({ preventScroll: true }),
      onOpen: (node) => {
        searchLook.close(false);
        const i = state.search.hits.findIndex((x) => x.node === node);
        state.search.active = i;
        pickHit();
      },
    });

    Object.assign(desk, { openSearch, closeSearch, runSearch, searchLook });
  };
})();
