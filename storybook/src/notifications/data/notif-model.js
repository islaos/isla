// The notifications' state, sizes and derived views: the island at rest, the arriving glance with its stack, the banner (collapsed, expanded or replying) and the history panel, each with the body the island springs to.
import { textWidth } from '../../pill/content/measure.js';
import { fonts } from '../../theme/tokens.js';
import { noteApps, notes, threadOf } from './notes.js';

// Sources: glance NotificationRow.qml:7-12 (56 / 26, 5 s ring); banner
// NotificationView.qml:16-18 (440, pad 14, r30, picture 40, lines 17,
// actions 30 at 10); ReplyField.qml:14 (36); history
// screen/NotificationsView.qml:11-12 (420, r34, pad 14 12 12) and
// NoticeRow.qml:7 (52, r18). Stack, group and thread values proposed.
export const notifSpec = {
  rest: { h: 32, r: 16, pad: 16, clock: '9:41' },
  glance: { h: 56, r: 26, padL: 10, padR: 16, gap: 12, face: 36, textMax: 300, dwell: 5, count: 24 },
  stack: { peek: 5, inset: 14, layers: 2 },
  banner: { w: 440, pad: 14, r: 30, picture: 40, textX: 12, line: 17, lines: 2, expandedLines: 6, gap: 10, action: 30, reply: 36, threadLine: 17, threadGap: 4 },
  history: { w: 420, r: 34, padT: 14, padX: 12, padB: 12, head: 48, headGap: 6, dnd: 44, label: 30, row: 52, rowGap: 4, sub: 40, peek: 6, foot: 40, footGap: 8, max: 600, empty: 196 },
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

const family = fonts.font;
const width = (text, size, weight = 400) => textWidth(text, { size, weight, family });

// The glance has gone by its own once its ring empties, unless a pointer
// holds it (proposed: hover pauses the ring, as a reader needs).
export function viewAt(st, t) {
  if (st.view === 'glance' && !st.hold && t >= st.arrivedAt + notifSpec.glance.dwell) return 'rest';
  if (st.view === 'banner' && st.reply?.status === 'sending' && t >= st.reply.at + replyTimes.send + replyTimes.close) return 'rest';
  return st.view;
}

// ReplyField.qml:186, 195: the send runs about 0.9 s, then "Sent" holds
// 0.7 s before the banner closes.
export const replyTimes = { send: 0.9, close: 0.7 };

// The reply's status at `t`: a send in flight turns to sent by itself.
export function replyStatusAt(st, t) {
  const r = st.reply;
  if (!r) return null;
  if (r.status === 'sending' && r.at != null && t >= r.at + replyTimes.send) return 'sent';
  return r.status;
}

// How much of the glance's 5 s is left, 1 to 0.
export function remainingAt(st, t) {
  const g = notifSpec.glance;
  const at = st.hold ? st.holdAt : t;
  return Math.max(0, Math.min(1, 1 - (at - st.arrivedAt) / g.dwell));
}

function glanceWidth(st) {
  const g = notifSpec.glance;
  const n = notes[st.note];
  const head = Math.min(g.textMax, width(n.from, 14, 700) + 6 + width(noteApps[n.app].name, 11));
  const column = Math.max(head, Math.min(g.textMax, width(n.body, 12)));
  const count = st.stack.length ? g.count + g.gap : 0;
  return g.padL + g.face + g.gap + column + g.gap + count + 4 + width('now', 12) + g.gap + 18 + g.padR;
}

// Body lines of a note in the banner, from its measured width.
export function bodyLines(id, expanded) {
  const b = notifSpec.banner;
  const text = b.w - 2 * b.pad - b.picture - b.textX;
  const lines = Math.ceil((width(notes[id].body, 13) * 1.04) / text);
  return Math.max(1, Math.min(expanded ? b.expandedLines : b.lines, lines));
}

// Whether the banner has more to show than its two lines: more body, or
// earlier messages in the same conversation.
export function canExpand(st) {
  const b = notifSpec.banner;
  const full = Math.ceil((width(notes[st.note].body, 13) * 1.04) / (b.w - 2 * b.pad - b.picture - b.textX));
  return full > b.lines || threadOf(st.note, idsOf(st)).length > 0;
}

export const idsOf = (st) => st.items.map((item) => item.id);

export function bannerHeight(st) {
  const b = notifSpec.banner;
  const thread = st.expanded ? threadOf(st.note, idsOf(st)).length : 0;
  const text = b.line + 2 + bodyLines(st.note, st.expanded) * b.line + thread * (b.threadLine + b.threadGap) + (thread ? 6 : 0);
  const below = st.reply ? b.gap + b.reply : b.gap + b.action;
  return b.pad + Math.max(b.picture, text) + below + b.pad;
}

export function historyHeight(st) {
  const h = notifSpec.history;
  const top = h.padT + h.head + h.headGap + (st.dnd ? h.dnd + 8 : 0);
  if (!st.items.length) return top + h.empty + h.padB;
  const blocks = sectionsOf(st).flatMap((section) => [h.label, ...section.groups.map((g) => groupHeight(g, st.open))]);
  const list = blocks.reduce((sum, x) => sum + x, 0) + (blocks.length - 1) * h.rowGap;
  return Math.min(h.max, top + list + h.footGap + h.foot + h.padB);
}

// A group's box: its newest row, then every message as a 40 tall line
// when it is open, or a peek of the stack under it when closed.
export function groupHeight(group, open) {
  const h = notifSpec.history;
  if (group.ids.length === 1) return h.row;
  return open.includes(group.key) ? h.row + group.ids.length * h.sub + 6 : h.row + h.peek;
}

// Pending (unread) and Earlier, each as conversations, newest first.
export function sectionsOf(st) {
  const make = (title, items) => {
    const groups = [];
    for (const item of items) {
      const key = notes[item.id].thread;
      const group = groups.find((g) => g.key === key);
      if (group) group.ids.push(item.id);
      else groups.push({ key, ids: [item.id] });
    }
    return { title, groups };
  };
  const pending = st.items.filter((i) => i.unread);
  const earlier = st.items.filter((i) => !i.unread);
  return [pending.length ? make('Pending', pending) : null, earlier.length ? make('Earlier', earlier) : null].filter(Boolean);
}

// The body the island springs to for `st` at `t`.
export function notifSizeOf(st, t) {
  const view = viewAt(st, t);
  if (view === 'glance') return { activity: 'pager', w: glanceWidth(st), h: notifSpec.glance.h, r: notifSpec.glance.r };
  if (view === 'banner') return { activity: 'notification', w: notifSpec.banner.w, h: bannerHeight(st), r: notifSpec.banner.r };
  if (view === 'history') return { activity: 'history', w: notifSpec.history.w, h: historyHeight(st), r: notifSpec.history.r };
  const r = notifSpec.rest;
  return { activity: 'pager', w: r.pad * 2 + width(r.clock, 14, 700) + (st.dnd ? 22 : 0), h: r.h, r: r.r };
}

// A note arriving now: it takes the glance, the one before joins the
// stack, and it lands at the top of the history as unread.
export function arrive(st, id, at) {
  const showing = viewAt(st, at) === 'glance' ? [st.note, ...st.stack] : [];
  const items = [{ id, unread: true }, ...st.items.filter((i) => i.id !== id)];
  if (st.dnd) return { items };
  return { view: 'glance', note: id, arrivedAt: at, stack: showing.slice(0, 3), hold: false, expanded: false, reply: null, items };
}

// The history as the island lives it: a glance that ran out, or a banner
// whose reply went, turns to rest at its deadline even when nothing was
// sent then, so springs and reveals see that change at its instant.
export function timelineOf(history) {
  const out = [];
  history.forEach((entry, i) => {
    const st = { ...entry.state, view: viewAt(entry.state, entry.at) };
    out.push({ at: entry.at, state: st });
    const due = st.view === 'glance' && !st.hold ? st.arrivedAt + notifSpec.glance.dwell : st.view === 'banner' && st.reply?.status === 'sending' && st.reply.at != null ? st.reply.at + replyTimes.send + replyTimes.close : null;
    const next = history[i + 1];
    if (due != null && due > entry.at && (!next || next.at > due)) out.push({ at: due, state: { ...st, view: 'rest', hold: false } });
  });
  return out;
}
