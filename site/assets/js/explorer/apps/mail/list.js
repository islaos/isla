// Mail's middle column (ListPane.qml): the search field, the head line with Refresh, the conversation rows or the empty state.
(function () {
  'use strict';

  const { h, glyph } = window.Isla;
  const K = window.IslaParts.appKit;
  const F = window.IslaParts.mailFormat;

  const NAMES = { primary: 'Primary', promotions: 'Promotions', social: 'Social', updates: 'Updates', forums: 'Forums' };
  const BOXES = { inbox: 'Inbox', starred: 'Starred', important: 'Important', sent: 'Sent', drafts: 'Drafts', spam: 'Spam', trash: 'Trash', all: 'All mail' };

  // ListHead.qml: what is listed and its unread count.
  function headOf(state, counts) {
    if (state.query) return { title: 'Search results', unread: 0 };
    if (state.category) return { title: NAMES[state.category], unread: counts.categories[state.category] || 0 };
    const label = counts.labels.find((l) => l.name === state.box);
    const unread = state.box === 'inbox' ? counts.inbox : state.box === 'spam' ? counts.spam : label ? label.count : 0;
    return { title: BOXES[state.box] || state.box, unread };
  }

  // SearchField.qml: "Search mail" with a / cap; Enter searches, Esc gives the keys back.
  function searchField(ctx) {
    const input = h('input', 'ml-input');
    input.type = 'search';
    input.placeholder = 'Search mail';
    input.setAttribute('aria-label', 'Search mail');
    const cap = K.keycap('/');
    const clear = K.circle({ glyph: 'close', label: 'Clear search', size: 28, glyphSize: 15, quiet: true, onClick: () => ctx.search('') });
    const el = h('label', 'ml-search', [glyph('magnify', 'ml-lens'), input, cap, clear]);
    input.addEventListener('keydown', (e) => {
      if (e.key === 'Enter') {
        e.preventDefault();
        ctx.search(input.value);
        ctx.focusKeys();
      } else if (e.key === 'Escape') {
        e.preventDefault();
        e.stopPropagation();
        input.value = ctx.state.query;
        ctx.focusKeys();
      } else if (e.key === 'ArrowDown') {
        e.preventDefault();
        ctx.focusKeys();
        ctx.move(1);
      }
    });
    return {
      el,
      input,
      render() {
        const active = !!ctx.state.query;
        if (document.activeElement !== input) input.value = ctx.state.query;
        el.classList.toggle('is-active', active);
        clear.hidden = !active;
        cap.hidden = active;
      },
    };
  }

  // ThreadRow.qml: one line when the list is wide, three beside the reader.
  function threadRow(ctx, t, now) {
    const { state } = ctx;
    const star = K.circle({
      glyph: t.starred ? 'star' : 'star_outline', label: t.starred ? 'Remove star' : 'Add star',
      size: 28, glyphSize: 15, dim: !t.starred, lit: t.starred, cls: 'ml-star',
      onClick: () => ctx.act(t.starred ? 'unstar' : 'star', t.id),
    });
    const cls = ['ml-row', t.unread && 'is-unread', state.openId === t.id && 'is-open', state.cursorId === t.id && 'is-cursor'];
    const row = h('div', cls.filter(Boolean).join(' '), [
      h('i', 'ml-dot'),
      h('span', 'ml-who', [h('span', 'ml-names', F.people(t.people)), t.count > 1 ? h('span', 'ml-n', String(t.count)) : null]),
      h('span', 'ml-subject', t.subject || '(no subject)'),
      h('span', 'ml-snippet', t.draft ? 'Draft: ' + t.snippet : t.snippet),
      h('span', 'ml-right', [t.attachments ? glyph('paperclip', 'ml-clip') : null, h('span', 'ml-date', F.listDate(t.date, now))]),
      star,
    ]);
    row.setAttribute('role', 'listitem');
    row.tabIndex = -1;
    row.dataset.id = t.id;
    row.setAttribute('aria-label', (t.unread ? 'Unread, ' : '') + F.people(t.people) + ', ' + t.subject + ', ' + F.listDate(t.date, now));
    row.addEventListener('click', () => ctx.open(t.id));
    return row;
  }

  function emptyOf(state, title) {
    if (state.query) return K.empty({ glyph: 'magnify', title: 'No messages match', text: 'Try other words, or Gmail\'s search words such as from: or has:attachment.' });
    return K.empty({ glyph: 'inbox', title: 'Nothing in ' + title, text: 'New mail shows here as it arrives.' });
  }

  function listPane(ctx) {
    const search = searchField(ctx);
    const title = h('b', 'ml-title');
    const unread = h('span', 'ml-unread');
    // ListHead.qml: "Updating" with the turning sync glyph while it asks Gmail again.
    const updating = h('span', 'ml-updating', [glyph('sync', 'ml-spin'), 'Updating']);
    updating.hidden = true;
    const refresh = K.circle({ glyph: 'refresh', label: 'Refresh', size: 28, glyphSize: 15, quiet: true, onClick: () => {
      updating.hidden = false;
      setTimeout(() => {
        updating.hidden = true;
        render();
      }, 900);
    } });
    const head = h('div', 'ml-head', [h('span', 'ml-head-text', [title, unread]), h('span', 'ml-head-end', [updating, refresh])]);
    const rows = h('div', 'ml-rows');
    rows.setAttribute('role', 'list');
    const el = h('section', 'ml-pane', [search.el, head, rows]);
    el.setAttribute('aria-label', 'Conversations');

    function render() {
      const { state } = ctx;
      const hd = headOf(state, ctx.store.counts());
      title.textContent = hd.title;
      unread.textContent = hd.unread > 0 ? hd.unread + ' unread' : '';
      search.render();
      const list = ctx.threads();
      const now = new Date();
      rows.setAttribute('aria-label', hd.title);
      rows.replaceChildren(...(list.length ? list.map((t) => threadRow(ctx, t, now)) : [emptyOf(state, hd.title)]));
      const cur = rows.querySelector('.is-cursor');
      if (cur) K.reveal(rows, cur);
    }
    return { el, render, focusSearch: () => { search.input.focus(); search.input.select(); } };
  }

  window.IslaParts.mailList = listPane;
})();
