// WhatsApp's Ctrl+K switcher: a search sheet over the dimmed panel, driven by keys.
(function () {
  'use strict';

  const { h, glyph } = window.Isla;
  const wa = window.IslaParts.wa;

  function sheetInput(rowsId) {
    const input = h('input', 'wa-sheet-input');
    input.type = 'text';
    input.placeholder = 'Search name or number';
    input.setAttribute('aria-label', 'Switch to a chat');
    input.setAttribute('autocomplete', 'off');
    input.setAttribute('role', 'combobox');
    input.setAttribute('aria-expanded', 'true');
    input.setAttribute('aria-controls', rowsId);
    return input;
  }

  // Arrows move the active match, Enter opens it, Esc closes the sheet.
  function sheetKeys(ctx, input, render) {
    const { state } = ctx;
    input.addEventListener('input', () => {
      state.query = input.value;
      state.active = 0;
      render();
    });
    input.addEventListener('keydown', (e) => {
      if (e.key === 'ArrowDown' || e.key === 'ArrowUp') {
        e.preventDefault();
        if (!state.matches.length) return;
        state.active = (state.active + (e.key === 'ArrowDown' ? 1 : -1) + state.matches.length) % state.matches.length;
        render();
      } else if (e.key === 'Enter') {
        e.preventDefault();
        if (state.matches.length) ctx.api.openChat(state.matches[state.active]);
      } else if (e.key === 'Escape') {
        e.preventDefault();
        e.stopPropagation();
        ctx.api.closeSwitcher(true);
      }
    });
  }

  // One match row: the pointer makes it active, a click opens its chat.
  function matchRow(ctx, rowsId, i, j, render) {
    const { chats, state } = ctx;
    const r = wa.chatRow(chats[i], i, 'div');
    r.setAttribute('role', 'option');
    r.id = rowsId + '-' + j;
    r.classList.toggle('is-active', j === state.active);
    r.setAttribute('aria-selected', j === state.active ? 'true' : 'false');
    r.addEventListener('pointermove', () => {
      if (state.active !== j) {
        state.active = j;
        render();
      }
    });
    r.addEventListener('click', (e) => {
      e.stopPropagation();
      ctx.api.openChat(i);
    });
    return r;
  }

  // `ctx` is the view's shared context: { chats, state, api }.
  wa.switcher = (ctx) => {
    const sheetRows = h('div', 'wa-sheet-rows');
    sheetRows.setAttribute('role', 'listbox');
    sheetRows.id = 'wa-sheet-rows-' + Math.random().toString(36).slice(2, 8);
    const input = sheetInput(sheetRows.id);
    const sheet = h('div', 'wa-sheet', [
      h('div', 'wa-sheet-search', [glyph('magnify'), input]),
      sheetRows,
      h('div', 'wa-sheet-foot', [h('span', null, '\u2191 \u2193 move'), h('span', null, 'Enter open'), h('span', null, 'Esc close')]),
    ]);
    const back = h('div', 'wa-sheet-back', sheet);
    back.addEventListener('click', (e) => {
      e.stopPropagation();
      if (e.target === back) ctx.api.closeSwitcher();
    });

    const render = () => {
      const { chats, state } = ctx;
      const q = state.query.trim().toLowerCase();
      state.matches = chats.map((c, i) => i).filter((i) => !q || chats[i].name.toLowerCase().includes(q));
      state.active = Math.min(state.active, Math.max(0, state.matches.length - 1));
      sheetRows.replaceChildren(...state.matches.map((i, j) => matchRow(ctx, sheetRows.id, i, j, render)));
      if (!state.matches.length) sheetRows.append(h('p', 'wa-sheet-empty', 'No chats, contacts or messages found'));
      input.setAttribute('aria-activedescendant', state.matches.length ? sheetRows.id + '-' + state.active : '');
    };
    sheetKeys(ctx, input, render);
    return { el: back, input, render };
  };
})();
