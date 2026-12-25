// The scrim that dims what lies behind a card or an overlay, faded in story time; a click on it or Escape dismisses what it serves.
import { useEffect } from 'react';
import { curves, useTweenWith } from '../core/use-track.js';

// Proposed timing (shell/scrim/Scrim.qml fades by a Behavior): in 200 ms
// OutCubic, out 140 ms InQuad, so dismissing is quicker than arriving.
export const scrimMotion = { inMs: 200, outMs: 140 };

// `shown` drives the fade; `onPress` (optional) dismisses, from a click on
// the dimmed area or Escape. `children` float above the dim at the same
// fade and do not dismiss when clicked. Fills its positioned parent.
export function Scrim({ shown, onPress, label = 'Dismiss', children }) {
  const level = useTweenWith(shown, (from, to) => ({
    duration: ((to ? scrimMotion.inMs : scrimMotion.outMs) / 1000) * Math.abs(to - from),
    ease: to ? curves.outCubic : curves.inQuad,
  }));
  useEffect(() => {
    if (!shown || !onPress) return undefined;
    const onKey = (e) => {
      if (e.key !== 'Escape' || e.defaultPrevented) return;
      e.preventDefault();
      onPress();
    };
    window.addEventListener('keydown', onKey);
    return () => window.removeEventListener('keydown', onKey);
  }, [shown, onPress]);
  if (level <= 0.001) return null;
  return (
    <div style={{ position: 'absolute', inset: 0, opacity: level, pointerEvents: shown ? 'auto' : 'none' }}>
      <div
        data-probe="scrim"
        aria-label={onPress ? label : undefined}
        onClick={onPress}
        style={{ position: 'absolute', inset: 0, background: 'var(--isla-scrim)' }}
      />
      {children}
    </div>
  );
}
