// One frame of the island at story time: the activity on screen, the body's springs, the pager's position and rows, and every reveal's progress.
import spec from '../pill.spec.json';
import { changesOf, positionAt, rowsAt, shapeAt } from './deck.js';
import { pillAt } from './pill-motion.js';
import { revealAt } from './tween.js';

const open = spec.states.open.body;

// The history's state at `t`: the last entry at or before it.
export function stateAt(history, t) {
  let state = history[0]?.state ?? {};
  for (const entry of history) if (entry.at <= t) state = entry.state;
  return state;
}

// Rows with Home's radius overridable from the controls.
function rowsWith(history, t, metrics, restRadius) {
  const rows = rowsAt(history, t, metrics);
  rows[0].r = restRadius;
  return rows;
}

// When the last notification arrived, for its life ring's drain.
function arrivedAt(history, time) {
  let at = null;
  let before = null;
  for (const entry of history) {
    if (entry.at > time) break;
    if (entry.state.glance === 'notification' && before !== 'notification') at = entry.at;
    before = entry.state.glance;
  }
  return at;
}

// Everything the view needs at `time`. `metrics` are the measured text
// sizes, `pairs` the body's spring pairs, `restRadius` Home's radius.
export function frameAt(history, time, { metrics, pairs, restRadius }) {
  // The open card wins over the pager (priority 50 over 0, IslaWindow).
  const targetAt = (t) => {
    if (stateAt(history, t).card) return { activity: 'card', w: open.width, h: open.height, r: open.radius };
    return { activity: 'pager', ...shapeAt(rowsWith(history, t, metrics, restRadius), positionAt(history, t)) };
  };
  const body = pillAt(time, targetAt, pairs);
  const rows = rowsWith(history, time, metrics, restRadius);
  const position = positionAt(history, time);
  const shape = shapeAt(rows, position);
  const cardShown = changesOf(history, (s) => Boolean(s.card));
  const pagerShown = changesOf(history, (s) => !s.card);
  const section = spec.card.section;
  const arrived = arrivedAt(history, time);
  const dwell = spec.states.notification.layout.lifeRing.dwellMs / 1000;
  return {
    body,
    openness: Math.max(0, Math.min(1, (body.h - spec.shape.compactHeight) / spec.shape.opennessSpan)),
    rows,
    position,
    shape,
    pagerReveal: revealAt(pagerShown, time, spec.pager.reveal),
    cardReveal: section.delays.map((delay) => revealAt(cardShown, time, { ...section, delay })),
    remaining: arrived === null ? 1 : Math.max(0, 1 - (time - arrived) / dwell),
  };
}
