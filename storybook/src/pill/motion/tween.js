// Qt's eased tweens (Behavior, Reveal) replayed from a history of target changes, so any instant of story time is exact.

export const ease = {
  linear: (k) => k,
  outCubic: (k) => 1 - (1 - k) ** 3,
  inQuad: (k) => k * k,
};

// Distinct targets in time order: a Behavior only runs when the value
// changes, so a repeated target is no change at all.
function distinct(changes) {
  return changes.filter((c, i) => i === 0 || c.target !== changes[i - 1].target);
}

function valueAt(seg, time) {
  const s = time - seg.at - seg.delay;
  if (s <= 0) return seg.from;
  if (seg.duration <= 0 || s >= seg.duration) return seg.to;
  return seg.from + (seg.to - seg.from) * seg.ease(s / seg.duration);
}

// The tween's value at `time`. `plan(from, to)` gives {duration, delay,
// ease} in seconds for a tween that starts at `from`: a new target
// interrupts the running tween where it stands, as Qt does.
export function tweenAt(changes, time, plan) {
  const list = distinct(changes);
  if (!list.length) return 0;
  let seg = { at: list[0].at, from: list[0].target, to: list[0].target, delay: 0, duration: 0, ease: ease.linear };
  for (const change of list.slice(1)) {
    if (change.at > time) break;
    const from = valueAt(seg, change.at);
    seg = { at: change.at, from, to: change.target, delay: 0, ...plan(from, change.target) };
  }
  return valueAt(seg, time);
}

// shell/ui/Reveal.qml:33-37: in after `delay`, inDuration OutCubic; out at
// once, outDuration InQuad; both scaled by the distance left to go.
export function revealAt(changes, time, { delay = 0, inDuration = 300, outDuration = 130 } = {}) {
  const shown = changes.map((c) => ({ at: c.at, target: c.target ? 1 : 0 }));
  return tweenAt(shown, time, (from, to) => ({
    delay: to ? delay / 1000 : 0,
    duration: ((to ? inDuration : outDuration) / 1000) * Math.abs(to - from),
    ease: to ? ease.outCubic : ease.inQuad,
  }));
}

// A fixed-length Behavior (MediaSlot's width and opacity).
export function fixedTweenAt(changes, time, ms, curve = ease.outCubic) {
  return tweenAt(changes, time, () => ({ duration: ms / 1000, ease: curve }));
}

// What a Reveal at `progress` looks like: opacity, scale from `fromScale`,
// and a CSS blur. MultiEffect's blurMax is a kernel radius, about three
// CSS deviations (GlancePage.qml:110-113), so blur * blurMax / 3 px.
export function revealStyle(progress, fromScale, blurMax = 20) {
  const p = Math.max(0, Math.min(1, progress));
  const blur = ((1 - p) * 0.7 * blurMax) / 3;
  return {
    opacity: p,
    transform: `scale(${fromScale + (1 - fromScale) * p})`,
    filter: blur > 0.05 ? `blur(${blur.toFixed(2)}px)` : undefined,
    visibility: p > 0.001 ? 'visible' : 'hidden',
  };
}
