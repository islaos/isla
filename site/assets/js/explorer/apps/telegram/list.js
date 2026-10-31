// Telegram's left column card: the menu and search, the folder tabs and the chat list.
(function () {
  'use strict';

  const { h, glyph } = window.Isla;
  const { button, avatar } = window.IslaParts.webPage;
  const tg = window.IslaParts.tg;

  // Who wrote the last message, before its text: You, or the sender in a group.
  function preview(c) {
    const m = tg.last(c);
    const who = m.out ? 'You' : c.kind === 'group' ? tg.PEOPLE[m.who].name.split(' ')[0] : '';
    return h('span', 'tg-preview', [who ? h('span', 'tg-preview-who', who + ': ') : null, m.text]);
  }

  function badges(c) {
    const out = [];
    if (c.mention) out.push(h('span', 'tg-badge tg-at', '@'));
    if (c.unread) out.push(h('span', 'tg-badge' + (c.muted ? ' is-muted' : ''), String(c.unread)));
    else if (c.pinned) out.push(glyph('pin', 'tg-pinned'));
    return out;
  }

  function row(ctx, c) {
    const m = tg.last(c);
    const on = tg.state.current === c.id;
    const b = button(
      'tg-row' + (on ? ' is-on' : ''),
      [
        avatar(c, 54),
        h('span', 'tg-row-text', [
          h('span', 'tg-row-top', [h('b', null, c.name), c.muted ? glyph('bell_off', 'tg-muted') : null, m.out ? glyph('check_all', 'tg-ticks') : null, h('time', null, m.time)]),
          h('span', 'tg-row-bottom', [preview(c), ...badges(c)]),
        ]),
      ],
      c.name + (c.unread ? ', ' + c.unread + ' unread' : ''),
      () => ctx.api.openChat(c.id)
    );
    if (on) b.setAttribute('aria-current', 'true');
    return b;
  }

  function tabs(ctx) {
    return tg.FOLDERS.map((f) => {
      const n = tg.folderUnread(f.id);
      const on = tg.state.folder === f.id;
      const b = button('tg-tab' + (on ? ' is-on' : ''), [f.name, n ? h('span', 'tg-badge', String(n)) : null], f.name, () => ctx.api.folder(f.id));
      b.setAttribute('role', 'tab');
      b.setAttribute('aria-selected', on ? 'true' : 'false');
      return b;
    });
  }

  // `ctx.api` opens chats, switches folders and filters by the search.
  tg.list = (ctx) => {
    const search = h('input', 'tg-search-input');
    search.type = 'search';
    search.placeholder = 'Search';
    search.setAttribute('aria-label', 'Search chats');
    search.addEventListener('input', () => ctx.api.search(search.value));
    const tabRow = h('div', 'tg-tabs');
    tabRow.setAttribute('role', 'tablist');
    const rows = h('div', 'tg-rows');
    const el = h('aside', 'tg-left', [h('div', 'tg-left-head', [h('span', 'tg-icon', glyph('menu')), h('label', 'tg-search', [glyph('magnify'), search])]), tabRow, rows]);
    return {
      el,
      render() {
        tabRow.replaceChildren(...tabs(ctx));
        const list = tg.visible();
        rows.replaceChildren(...(list.length ? list.map((c) => row(ctx, c)) : [h('p', 'tg-empty', 'No chats match "' + tg.state.query.trim() + '".')]));
      },
    };
  };
})();
