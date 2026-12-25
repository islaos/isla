// The notifications' measures (from the QML they follow) and the state a story starts from.

// Sources: glance NotificationRow.qml:7-12 (56 / 26, 5 s ring); banner
// NotificationView.qml:16-18 (440, pad 14, r30, picture 40, lines 17,
// actions 30 at 10); ReplyField.qml:14 (36); history
// screen/NotificationsView.qml:11-12 (420, r34, pad 14 12 12) and
// NoticeRow.qml:7 (52, r18). Stack, group and thread values proposed.
export const notifSpec = {
  rest: { h: 32, r: 16, pad: 16, clock: '9:41' },
  glance: { h: 56, r: 26, padL: 10, padR: 16, gap: 12, face: 36, textMax: 300, dwell: 5, count: 24 },
  stack: { peek: 5, inset: 14, layers: 2 },
  banner: {
    w: 440,
    pad: 14,
    r: 30,
    picture: 40,
    textX: 12,
    line: 17,
    lines: 2,
    expandedLines: 6,
    gap: 10,
    action: 30,
    reply: 36,
    threadLine: 17,
    threadGap: 4,
  },
  history: {
    w: 420,
    r: 34,
    padT: 14,
    padX: 12,
    padB: 12,
    head: 48,
    headGap: 6,
    dnd: 44,
    label: 30,
    row: 52,
    rowGap: 4,
    sub: 40,
    peek: 6,
    foot: 40,
    footGap: 8,
    max: 600,
    empty: 196,
  },
};

export const notifBase = {
  view: 'rest',
  note: null,
  arrivedAt: 0,
  stack: [],
  hold: false,
  expanded: false,
  reply: null,
  items: [
    { id: 'platform', unread: true },
    { id: 'review', unread: false },
    { id: 'updates', unread: false },
    { id: 'lena', unread: false },
    { id: 'invoice', unread: false },
  ],
  open: [],
  dnd: false,
  menu: null,
  toast: null,
  undo: null,
};
