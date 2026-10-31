// Calendar's 40 px toolbar (Toolbar.qml) and 30 px status line (StatusLine.qml): back, forward, Today, the date chip, search, the modes, + New; sync and keys.
(function () {
  'use strict';

  const { h, glyph } = window.Isla;
  const K = window.IslaParts.appKit;
  const D = window.IslaParts.calDates;

  const MODES = [['agenda', 'Agenda'], ['week', 'Week'], ['month', 'Month']];

  // SearchField.qml: 180 wide at rest, the whole row while searching.
  function searchField(v) {
    const input = h('input', 'ct-input');
    input.type = 'search';
    input.placeholder = 'Search events';
    input.setAttribute('aria-label', 'Search events');
    const cap = K.keycap('/');
    const close = K.circle({ glyph: 'close', label: 'Close search (Esc)', size: 28, glyphSize: 15, quiet: true, onClick: () => v.closeSearch(false) });
    const el = h('label', 'ct-search', [glyph('magnify', 'ct-lens'), input, cap, close]);
    input.addEventListener('focus', () => { if (!v.state.searchOpen) v.openSearch(); });
    input.addEventListener('input', () => v.setSearch(input.value));
    input.addEventListener('keydown', (e) => {
      if (e.key === 'Escape') {
        e.preventDefault();
        e.stopPropagation();
        v.closeSearch(false);
        v.focusKeys();
      } else if (e.key === 'Enter' || e.key === 'ArrowDown') {
        e.preventDefault();
        v.focusKeys();
      }
    });
    return {
      el, input,
      render() {
        const on = v.state.searchOpen;
        if (document.activeElement !== input) input.value = v.state.search;
        cap.hidden = on;
        close.hidden = !on;
      },
    };
  }

  function toolbar(v) {
    const chip = h('button', 'ct-chip', [h('b', 'ct-chip-text'), glyph('chevron_down', 'ct-chip-glyph')]);
    chip.type = 'button';
    chip.title = 'Go to a date (G)';
    chip.addEventListener('click', (e) => { e.stopPropagation(); v.toggleJump(); });
    const left = h('div', 'ct-side ct-left', [
      h('span', 'ct-steps', [
        K.circle({ glyph: 'chevron_left', label: 'Previous (Alt+Left)', size: 34, glyphSize: 17, quiet: true, onClick: () => v.step(-1) }),
        K.circle({ glyph: 'chevron_right', label: 'Next (Alt+Right)', size: 34, glyphSize: 17, quiet: true, onClick: () => v.step(1) }),
      ]),
      K.pill({ text: 'Today', onClick: () => v.goToday() }),
      chip,
    ]);
    const modes = h('div', 'ct-modes', MODES.map(([id, label]) => {
      const b = h('button', 'ct-mode', label);
      b.type = 'button';
      b.dataset.mode = id;
      b.addEventListener('click', () => v.setMode(id));
      return b;
    }));
    modes.setAttribute('role', 'group');
    modes.setAttribute('aria-label', 'View');
    const right = h('div', 'ct-side ct-right', [modes, K.pill({ accent: true, glyph: 'plus', text: 'New', onClick: () => v.compose('quick') })]);
    const search = searchField(v);
    const el = h('div', 'ct-bar', [left, search.el, right]);
    function render() {
      const s = v.state;
      el.classList.toggle('is-searching', s.searchOpen);
      chip.firstChild.textContent = D.chipTitle(s.mode, s.day);
      for (const b of modes.children) {
        const on = !s.searchOpen && s.mode === b.dataset.mode;
        b.classList.toggle('is-on', on);
        b.setAttribute('aria-pressed', String(on));
      }
      search.render();
    }
    return { el, render, focusSearch: () => search.input.focus({ preventScroll: true }) };
  }

  // StatusLine.qml: "Synced 2 min ago · 2 accounts" and the keys.
  function statusLine() {
    return h('footer', 'cs-status', [
      h('span', 'cs-sync', [glyph('check_circle_outline'), h('span', null, 'Synced 2 min ago · 2 accounts')]),
      h('span', 'cs-keys', [
        K.keyHint(['N'], 'New'), K.keyHint(['G'], 'Go to'), K.keyHint(['/'], 'Search'), K.keyHint(['1', '2', '3'], 'views'), K.keyHint(['Esc'], 'Close'),
      ]),
    ]);
  }

  window.IslaParts.calToolbar = { toolbar, statusLine };
})();
