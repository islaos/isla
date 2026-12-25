// Story-time tracks of a value: every change stamped with the clock's time, so its tween or spring replays the same frame at any instant.
import { useRef } from 'react';
import { useClock } from '../../clock/clock.js';
import { springAt } from '../../motion/spring.js';
import { ease, tweenAt } from '../../pill/motion/tween.js';

// Qt's curves the kit uses: the tween module's three plus OutBack
// (CircleButton.qml:55, overshoot 1.70158).
export const curves = {
  ...ease,
  outBack: (k) => 1 + 2.70158 * (k - 1) ** 3 + 1.70158 * (k - 1) ** 2,
};

// The springs and tweens every kit part shares, in seconds or SwiftUI terms.
export const motion = {
  // Press scale, proposed (replaces CircleButton's 160 ms OutBack tween): a
  // light underdamped spring that retargets mid press and bounces on release.
  press: { response: 0.2, dampingFraction: 0.62, epsilon: 0.001 },
  // OverlayMotion.qml:17-30: menus, popovers and sheets coming in.
  overlayIn: { response: 0.3, dampingFraction: 0.86, epsilon: 0.002 },
  // A selection that slides (the segmented thumb, the workspace lens).
  slide: { response: 0.36, dampingFraction: 0.8, epsilon: 0.05 },
  hoverMs: 140,
  focusMs: 120,
};

// The changes of `value`: [{at, target}], a new entry whenever it differs
// from the last one, anything recorded after now dropped (recording over
// the tape, as useHistory does). `from` (optional) is where a part that
// mounts mid story comes from, so it animates in from its mount instant.
export function useTrack(value, from) {
  const { time } = useClock();
  const ref = useRef(null);
  if (ref.current === null)
    ref.current =
      from === undefined || from === value
        ? [{ at: 0, target: value }]
        : [
            { at: 0, target: from },
            { at: time, target: value },
          ];
  const list = ref.current;
  if (list[list.length - 1].target !== value)
    ref.current = [...list.filter((c) => c.at <= time), { at: time, target: value }];
  return { changes: ref.current, time };
}

const numeric = (changes) => changes.map((c) => ({ at: c.at, target: Number(c.target) }));

// A fixed tween of `value` (a number or a boolean as 0 and 1).
export function useTween(value, ms = motion.hoverMs, curve = curves.outCubic) {
  const { changes, time } = useTrack(value);
  return tweenAt(numeric(changes), time, () => ({ duration: ms / 1000, ease: curve }));
}

// A tween whose plan depends on the direction: `plan(from, to)` gives
// {duration (s), delay (s), ease}, a zero duration snapping (HoverFill's
// `instant` press).
export function useTweenWith(value, plan) {
  const { changes, time } = useTrack(value);
  return tweenAt(numeric(changes), time, plan);
}

// A spring that chases `value` (a number or a boolean).
export function useSpring(value, params = motion.slide) {
  const { changes, time } = useTrack(value);
  return springAt(numeric(changes), time, params).value;
}

// Whether the viewer asked for less motion: Theme.reducedMotion's twin.
export function prefersReducedMotion() {
  return typeof window !== 'undefined' && window.matchMedia?.('(prefers-reduced-motion: reduce)').matches;
}
