// How the notifications' state moves through time: what shows at `t`, a reply's status, the glance's ring, a note arriving, and the history with its deadlines made explicit.
import { notifSpec } from './notif-spec.js';

// The glance has gone by its own once its ring empties, unless a pointer
// holds it (proposed: hover pauses the ring, as a reader needs).
export function viewAt(st, t) {
  if (st.view === 'glance' && !st.hold && t >= st.arrivedAt + notifSpec.glance.dwell) return 'rest';
  if (st.view === 'banner' && st.reply?.status === 'sending' && t >= st.reply.at + replyTimes.send + replyTimes.close)
    return 'rest';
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

// A note arriving now: it takes the glance, the one before joins the
// stack, and it lands at the top of the history as unread.
export function arrive(st, id, at) {
  const showing = viewAt(st, at) === 'glance' ? [st.note, ...st.stack] : [];
  const items = [{ id, unread: true }, ...st.items.filter((i) => i.id !== id)];
  if (st.dnd) return { items };
  return {
    view: 'glance',
    note: id,
    arrivedAt: at,
    stack: showing.slice(0, 3),
    hold: false,
    expanded: false,
    reply: null,
    items,
  };
}

// The history as the island lives it: a glance that ran out, or a banner
// whose reply went, turns to rest at its deadline even when nothing was
// sent then, so springs and reveals see that change at its instant.
export function timelineOf(history) {
  const out = [];
  history.forEach((entry, i) => {
    const st = { ...entry.state, view: viewAt(entry.state, entry.at) };
    out.push({ at: entry.at, state: st });
    const due =
      st.view === 'glance' && !st.hold
        ? st.arrivedAt + notifSpec.glance.dwell
        : st.view === 'banner' && st.reply?.status === 'sending' && st.reply.at != null
          ? st.reply.at + replyTimes.send + replyTimes.close
          : null;
    const next = history[i + 1];
    if (due != null && due > entry.at && (!next || next.at > due))
      out.push({ at: due, state: { ...st, view: 'rest', hold: false } });
  });
  return out;
}
