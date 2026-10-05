// WhatsApp's chat list card: search, filter chips and one row per chat.
(function () {
  'use strict';

  const { h, glyph } = window.Isla;
  const wa = window.IslaParts.wa;

  // `ctx` is the view's shared context: { chats, state, api }.
  wa.chatList = (ctx) => {
    const rows = h('div', 'wa-rows');
    const el = h('aside', 'wa-list', [
      h('div', 'wa-lhead', [
        h('span', 'wa-search', [glyph('magnify'), h('span', null, 'Search or start a new chat')]),
        h('span', 'wa-hbtn', glyph('chat_plus')),
        h('span', 'wa-hbtn', glyph('dots')),
      ]),
      h('div', 'wa-chips', ['All', 'Unread', 'Favorites', 'Groups'].map((c, i) => h('span', 'wa-chip' + (i === 0 ? ' is-on' : ''), c))),
      rows,
    ]);
    el.setAttribute('aria-label', 'Chats');

    const render = () => {
      const { chats, state } = ctx;
      rows.replaceChildren(
        ...chats.map((c, i) => {
          const b = wa.button('wa-row-btn' + (i === state.current ? ' is-current' : ''), wa.chatRow(c, i), c.name, () => ctx.api.openChat(i));
          if (i === state.current) b.setAttribute('aria-current', 'true');
          return b;
        })
      );
    };
    return { el, render };
  };
})();
