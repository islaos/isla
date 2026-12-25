// Story-time motion the settings screens share: whether a layer is alive, a page's slide between stack levels, and the groups' stagger.
import { prefersReducedMotion } from '../../kit/core/use-track.js';
import { changesOf } from '../../pill/motion/deck.js';
import { revealAt, revealStyle } from '../../pill/motion/tween.js';

// ControlPage.qml: groups revealed 40 ms apart from 0.96, after the
// head's 80 ms; Reveal.qml's 300 ms OutCubic in, 130 ms InQuad out.
export const pageMotion = {
  headDelay: 80,
  groupDelay: 120,
  stagger: 40,
  fromScale: 0.96,
  slide: 24,
  inMs: 260,
  outMs: 120,
  linger: 300,
};

// Whether `select(state)` holds at `time`, or did within `linger` ms, so
// a leaving layer can play its own exit.
export function alive(history, time, select, linger = pageMotion.linger) {
  return revealAt(changesOf(history, select), time, { inDuration: 1, outDuration: linger }) > 0;
}

// A page's progress in: `select(state)` true while it is the page on top.
export function pageProgress(history, time, select, delay = 60) {
  const changes = changesOf(history, select);
  if (prefersReducedMotion()) return revealAt(changes, time, { inDuration: 120, outDuration: 120 });
  return revealAt(changes, time, { delay, inDuration: pageMotion.inMs, outDuration: pageMotion.outMs });
}

// Proposed: a deeper page slides in 24 px from the right and the one it
// covers drifts left as it fades (`dir` +1 deeper, -1 the way back), so
// the stack has a direction; today the pages crossfade in place.
export function pageStyle(p, dir = 1) {
  const reduced = prefersReducedMotion();
  return {
    opacity: p,
    transform: reduced ? undefined : `translateX(${((1 - p) * pageMotion.slide * dir).toFixed(2)}px)`,
    pointerEvents: p < 0.5 ? 'none' : undefined,
  };
}

// The reveal look of a page's group `i`, from the moment `select(state)`
// turned true: ControlPage.qml's stagger.
export function staggerOf(history, time, select) {
  const changes = changesOf(history, select);
  const reduced = prefersReducedMotion();
  return (i) => {
    const delay = pageMotion.groupDelay + pageMotion.stagger * i;
    const p = reduced
      ? revealAt(changes, time, { inDuration: 120, outDuration: 120 })
      : revealAt(changes, time, { delay, outDuration: 1 });
    return revealStyle(p, reduced ? 1 : pageMotion.fromScale, 12);
  };
}
