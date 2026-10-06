// The Pending card: the notifications screen with Pending, then Earlier, and Mark all as read.
(function () {
  'use strict';

  const { Views, h, glyph, rv } = window.Isla;
  const { notifyPicture, notifyAppName } = window.IslaParts;
  // At most five rows: three of Pending, Earlier takes the rest.
  const PENDING_ROWS = 3;
  const EARLIER_ROWS = 2;
  const call = (fn, arg) => (e) => {
    e.stopPropagation();
    if (fn) fn(arg);
  };

  // NoticeRow.qml: 52 tall on the raised group, radius 18: the picture 36
  // at x 8, the sender 13 bold and the text 12 dim, the app 12 dim over the
  // time 11 faint at the right. Pending rows open; Earlier ones sit back.
  function noticeRow(m, open) {
    const row = h(open ? 'button' : 'div', 'i-pc-row' + (open ? '' : ' is-earlier'), [
      notifyPicture(m, 36),
      h('span', 'i-pc-text', [h('b', null, m.from || ''), h('span', null, m.text || '')]),
      h('span', 'i-pc-meta', [h('span', null, notifyAppName(m)), h('span', 'i-pc-when', m.when || 'now')]),
    ]);
    if (open) {
      row.type = 'button';
      row.addEventListener('click', call(open, m));
    }
    return row;
  }

  // ScreenHead.qml: the tray glyph in a 40 px chip, "Notifications" and
  // "N pending, M today", and Close.
  function screenHead(d, pending, today) {
    const close = h('button', 'i-pc-close', glyph('chevron_up'));
    close.type = 'button';
    close.setAttribute('aria-label', 'Close');
    close.title = 'Close';
    close.addEventListener('click', call(d.onClose));
    const sub = (pending ? pending + ' pending' : 'nothing pending') + ', ' + today + ' today';
    return h('div', 'i-pc-head', [
      h('span', 'i-pc-mark', glyph('tray_full')),
      h('span', 'i-pc-title', [h('b', null, 'Notifications'), h('span', null, sub)]),
      close,
    ]);
  }

  // The rows of one section, or the "All read" line when it is empty.
  function noticeList(list, open, empty) {
    if (!list.length) return h('div', 'i-pc-empty', [glyph('check_all'), empty]);
    return h('div', 'i-pc-list', list.map((m) => noticeRow(m, open)));
  }

  // MarkAllRead.qml: the foot, "(N more)" when rows did not fit.
  function markAll(d, more) {
    const text = more > 0 ? 'Mark all as read (' + more + ' more)' : 'Mark all as read';
    const all = h('button', 'i-pc-markall', [h('span', null, text), glyph('check_all')]);
    all.type = 'button';
    all.addEventListener('click', call(d.onMarkAll));
    return all;
  }

  // NotificationsView.qml from the Pending glance, 420 wide, radius 34.
  // `d.pending` (default d.messages) and `d.earlier` are messages ({ app,
  // from, where, text, when, icon }); `d.today` counts today's; callbacks
  // `onOpen(m)`, `onMarkAll()`, `onClose()`. Earlier takes the rows
  // Pending leaves of five.
  Views.card_pending = (d) => {
    const pending = d.pending || d.messages || [];
    const shown = pending.slice(0, PENDING_ROWS);
    const earlier = (d.earlier || []).slice(0, Math.max(1, PENDING_ROWS + EARLIER_ROWS - Math.max(1, shown.length)));
    const today = d.today === undefined ? pending.length + earlier.length : d.today;
    const parts = [
      rv(screenHead(d, pending.length, today), 60),
      rv(h('div', 'i-pc-section', 'Pending'), 90),
      rv(noticeList(shown, d.onOpen || (() => {}), 'All read'), 100, '0.97'),
    ];
    if (earlier.length) {
      parts.push(rv(h('div', 'i-pc-section', 'Earlier'), 130), rv(noticeList(earlier, null, ''), 140, '0.97'));
    }
    if (pending.length) parts.push(rv(markAll(d, pending.length - shown.length), 170, '0.97'));
    return { el: h('div', 'i-view-inner', h('div', 'i-pc', parts)), w: 420, radius: 34 };
  };
})();
