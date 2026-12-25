// The glance pager in story time: the deck position spring, each row's size, the blended pill shape and each page's slide, shrink, blur and fade.
import { springAt } from '../../motion/spring.js';
import spec from '../pill.spec.json';
import { fixedTweenAt } from './tween.js';

const { pager } = spec;
const slot = spec.states.media.layout.slot;

// The carousel's order: Home first, a notification joins right after it
// (TempState.arrive inserts after the glance on screen).
export const glanceIndex = { home: 0, notification: 1 };

export function changesOf(history, select) {
  return history.map((entry) => ({ at: entry.at, target: select(entry.state) }));
}

// Deck.pos (Deck.qml:70): 0.36 / 0.8, epsilon 0.0005, chasing the index
// of the glance on screen.
export function positionAt(history, time) {
  const changes = changesOf(history, (s) => glanceIndex[s.glance] ?? 0);
  return springAt(changes, time, spec.springs.pagerPosition).value;
}

// MediaSlot.qml:14-28: 28 px while music plays, the width 320 ms and the
// opacity 240 ms, both OutCubic.
export function mediaSlotAt(history, time) {
  return {
    width: fixedTweenAt(
      changesOf(history, (s) => (s.media ? slot.width : 0)),
      time,
      slot.widthMs,
    ),
    opacity: fixedTweenAt(
      changesOf(history, (s) => (s.media ? 1 : 0)),
      time,
      slot.opacityMs,
    ),
  };
}

// The rows in the carousel at `time`, each {key, w, h, r}. Home's width is
// ceil(16 + art slot + clock + wave slot + 16) (HomeRow.qml:37, RestForm);
// the notification stays listed once it has arrived, as it does until the
// pager settles back home.
export function rowsAt(history, time, metrics) {
  const media = mediaSlotAt(history, time);
  const home = spec.states.rest.layout;
  const rows = [
    {
      key: 'home',
      w: Math.ceil(home.paddingLeft + 2 * media.width + metrics.clock + home.paddingRight),
      h: spec.states.rest.body.height,
      r: spec.states.rest.body.radius,
      media,
    },
  ];
  const arrived = history.some((entry) => entry.at <= time && entry.state.glance === 'notification');
  if (arrived) rows.push({ key: 'notification', ...metrics.notification });
  return rows;
}

// GlancePager.shapeAt (GlancePager.qml:59-76): the two neighbours' sizes
// blended at the fractional position, plus a rubber band past either end.
export function shapeAt(rows, p) {
  const n = rows.length;
  const clamped = Math.max(0, Math.min(n - 1, p));
  const i0 = Math.floor(clamped);
  const i1 = Math.min(n - 1, i0 + 1);
  const f = clamped - i0;
  const a = rows[i0];
  const b = rows[i1];
  const over = p < 0 ? -p : p > n - 1 ? p - (n - 1) : 0;
  return {
    w: a.w + (b.w - a.w) * f + Math.min(pager.rubberBand.max, over * pager.rubberBand.perGlance),
    h: a.h + (b.h - a.h) * f,
    r: a.r + (b.r - a.r) * f,
  };
}

// A page at signed distance d from the position (GlancePage.qml:70-79):
// slides d * travel, shrinks to 0.9, blurs up to 6 px, fades 1 - |d|.
export function pageLook(d, travel) {
  const ad = Math.abs(d);
  const page = pager.page;
  const blur = Math.max(0, Math.min(page.blurMax, (ad - page.blurFrom) * page.blurPerGlance));
  return {
    dx: d * travel,
    scale: 1 - Math.min(ad, 1) * page.scaleDrop,
    blur,
    opacity: Math.max(0, Math.min(1, 1 - ad)),
  };
}
