// The body the island springs to for each notification view, and the lists and lines that size it.
import { textWidth } from '../../pill/content/measure.js';
import { fonts } from '../../theme/tokens.js';
import { noteApps, notes, threadOf } from './notes.js';
import { notifSpec } from './notif-spec.js';
import { viewAt } from './notif-time.js';

const family = fonts.font;
const width = (text, size, weight = 400) => textWidth(text, { size, weight, family });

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
  const text =
    b.line + 2 + bodyLines(st.note, st.expanded) * b.line + thread * (b.threadLine + b.threadGap) + (thread ? 6 : 0);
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
  return [pending.length ? make('Pending', pending) : null, earlier.length ? make('Earlier', earlier) : null].filter(
    Boolean,
  );
}

// The body the island springs to for `st` at `t`.
export function notifSizeOf(st, t) {
  const view = viewAt(st, t);
  if (view === 'glance') return { activity: 'pager', w: glanceWidth(st), h: notifSpec.glance.h, r: notifSpec.glance.r };
  if (view === 'banner')
    return { activity: 'notification', w: notifSpec.banner.w, h: bannerHeight(st), r: notifSpec.banner.r };
  if (view === 'history')
    return { activity: 'history', w: notifSpec.history.w, h: historyHeight(st), r: notifSpec.history.r };
  const r = notifSpec.rest;
  return { activity: 'pager', w: r.pad * 2 + width(r.clock, 14, 700) + (st.dnd ? 22 : 0), h: r.h, r: r.r };
}
