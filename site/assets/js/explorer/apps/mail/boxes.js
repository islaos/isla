// Mail's box pane (BoxPane.qml, BoxRow.qml, box-items.js): Inbox and its categories, the system boxes, the labels and Notifications; a 52 px rail while reading.
(function () {
  'use strict';

  const { h, glyph } = window.Isla;

  const CATEGORIES = [
    ['primary', 'Primary', 'inbox'],
    ['promotions', 'Promotions', 'tag_outline'],
    ['social', 'Social', 'social'],
    ['updates', 'Updates', 'information'],
    ['forums', 'Forums', 'forum_outline'],
  ];
  const ROLES = [
    ['starred', 'Starred', 'star_outline'],
    ['important', 'Important', 'important'],
    ['sent', 'Sent', 'send_outline'],
    ['drafts', 'Drafts', 'f_text'],
    ['spam', 'Spam', 'spam'],
    ['trash', 'Trash', 'delete_outline'],
    ['all', 'All mail', 'archive'],
  ];

  // [{ kind, box, category, name, glyph, count }] from the store's counts.
  function rows(c) {
    const out = [{ kind: 'box', box: 'inbox', category: '', name: 'Inbox', glyph: 'inbox', count: c.inbox }];
    for (const [id, name, g] of CATEGORIES) out.push({ kind: 'category', box: 'inbox', category: id, name, glyph: g, count: c.categories[id] });
    for (const [id, name, g] of ROLES) {
      const count = id === 'drafts' ? c.drafts : id === 'spam' ? c.spam : 0;
      out.push({ kind: 'box', box: id, category: '', name, glyph: g, count });
    }
    if (c.labels.length) out.push({ kind: 'labels', name: 'Labels' });
    for (const l of c.labels) out.push({ kind: 'label', box: l.name, category: '', name: l.name, glyph: 'label_outline', count: l.count });
    return out;
  }

  function isCurrent(state, item, rail) {
    return !state.query && item.box === state.box && (rail || item.category === (state.category || ''));
  }

  function boxRow(ctx, item, rail) {
    const { state } = ctx;
    const unreadCount = item.count > 0 && item.box !== 'drafts';
    const selected = isCurrent(state, item, rail);
    const cls = ['mb-row', item.kind === 'category' && 'is-category', selected && 'is-selected', unreadCount && 'is-unread'];
    const b = h('button', cls.filter(Boolean).join(' '), [
      glyph(item.glyph, 'mb-glyph'),
      rail && unreadCount ? h('i', 'mb-dot') : null,
      h('span', 'mb-name', item.name),
      item.count > 0 ? h('span', 'mb-count', item.count > 9999 ? '9999+' : String(item.count)) : null,
    ]);
    b.type = 'button';
    b.setAttribute('aria-label', item.name + (item.count > 0 ? ', ' + item.count : ''));
    if (selected) b.setAttribute('aria-current', 'true');
    b.addEventListener('click', () => ctx.goBox(item.box, item.category));
    return b;
  }

  function boxPane(ctx) {
    const list = h('div', 'mb-list');
    const bell = h('button', 'mb-row mb-settings', [glyph('bell_outline', 'mb-glyph'), h('span', 'mb-name', 'Notifications')]);
    bell.type = 'button';
    bell.setAttribute('aria-label', 'Notifications settings');
    bell.addEventListener('click', () => ctx.emit('open-app', { id: 'settings', target: { page: 'mail' } }));
    const el = h('nav', 'mb-pane', [list, h('div', 'mb-foot', bell)]);
    el.setAttribute('aria-label', 'Mailboxes');

    function render() {
      const rail = !!ctx.state.openId;
      el.classList.toggle('is-rail', rail);
      const items = rows(ctx.store.counts()).filter((i) => !rail || i.kind === 'box');
      list.replaceChildren(...items.map((item) => (item.kind === 'labels' ? h('span', 'mb-heading', item.name) : boxRow(ctx, item, rail))));
    }
    return { el, render };
  }

  window.IslaParts.mailBoxes = boxPane;
})();
