// A hub section placed on the sheet and revealed in story time: shell/ui/Reveal.qml (in after its delay, 300 ms OutCubic; out at once, 130 ms InQuad; blurred in motion).
import { prefersReducedMotion } from '../../../kit/core/use-track.js';
import { revealAt, revealStyle } from '../../../pill/motion/tween.js';

// The reveal's progress for `changes` ([{at, target: bool}]) at `time`.
// Under reduced motion a 120 ms crossfade with no delay (Reveal.qml:31-36).
export function revealProgress(changes, time, delay = 0) {
  if (prefersReducedMotion()) return revealAt(changes, time, { delay: 0, inDuration: 120, outDuration: 120 });
  return revealAt(changes, time, { delay });
}

// `changes` and `time` drive it; `x`, `y`, `width`, `height` place it;
// `origin` is the transform origin ('left', 'right', 'center' or 'top');
// `fromScale` 0.94 (Reveal's default) or 0.97 for a HubSection.
export function Section({
  changes,
  time,
  delay = 0,
  x,
  y,
  width,
  height,
  origin = 'center',
  fromScale = 0.94,
  right,
  children,
  label,
}) {
  const p = revealProgress(changes, time, delay);
  const look = revealStyle(p, prefersReducedMotion() ? 1 : fromScale);
  return (
    <div
      role={label ? 'group' : undefined}
      aria-label={label}
      aria-hidden={p < 0.5 ? true : undefined}
      inert={p < 0.5 ? true : undefined}
      style={{
        position: 'absolute',
        left: right == null ? x : undefined,
        right,
        top: y,
        width,
        height,
        transformOrigin: origin,
        ...look,
      }}
    >
      {children}
    </div>
  );
}
