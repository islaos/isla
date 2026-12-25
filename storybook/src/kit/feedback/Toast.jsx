// The toast (shell/control/parts/CardToast.qml): a raised capsule that rises 8 px into place, dwells 2.6 s in story time and can carry one action.
import { useState } from 'react';
import { useClock } from '../../clock/clock.js';
import { Glyph } from '../../pill/content/bits.jsx';
import { tweenAt } from '../../pill/motion/tween.js';
import { curves, useTrack } from '../core/use-track.js';
import { Button } from '../buttons/Button.jsx';

// CardToast.qml: 36 high, radius 18, raisedHigh, 13 px bold ink, 16 px
// each side; rises 8 px over 200 ms OutCubic and fades in over 180 ms;
// shows for 2.6 s. The action (proposed) sits 4 px from the right edge as
// a small quiet button and adds 3 s to the dwell, since it needs reading.
export const toastSpec = {
  height: 36,
  radius: 18,
  padX: 16,
  text: 13,
  glyph: 16,
  rise: 8,
  riseMs: 200,
  fadeMs: 180,
  outMs: 140,
  dwell: 2.6,
  actionDwell: 5.6,
};

const n = (changes) => changes.map((c) => ({ at: c.at, target: c.target ? 1 : 0 }));

// The capsule. `shown` drives the motion; `text`, `glyph`, `tone`
// ('neutral', 'success', 'danger' for the glyph ink), `action` ({label,
// onPress}) and `appear` (rise in from the instant it mounts).
export function Toast({ shown = true, text, glyph, tone = 'neutral', action, appear = false, style }) {
  const { changes, time } = useTrack(shown, appear ? false : undefined);
  const rise = tweenAt(n(changes), time, (_from, to) => ({
    duration: (to ? toastSpec.riseMs : toastSpec.outMs) / 1000,
    ease: to ? curves.outCubic : curves.inQuad,
  }));
  const fade = tweenAt(n(changes), time, (_from, to) => ({
    duration: (to ? toastSpec.fadeMs : toastSpec.outMs) / 1000,
    ease: to ? curves.outCubic : curves.inQuad,
  }));
  if (fade <= 0.001) return null;
  const ink = { neutral: 'var(--isla-inkDim)', success: 'var(--isla-success)', danger: 'var(--isla-danger)' }[tone];
  return (
    <div
      role="status"
      aria-live="polite"
      style={{
        height: toastSpec.height,
        borderRadius: toastSpec.radius,
        background: 'var(--isla-raisedHigh)',
        boxShadow: '0 6px 20px var(--isla-shadow)',
        color: 'var(--isla-ink)',
        display: 'inline-flex',
        alignItems: 'center',
        gap: 8,
        padding: `0 ${action ? 4 : toastSpec.padX}px 0 ${glyph ? 12 : toastSpec.padX}px`,
        fontSize: toastSpec.text,
        fontWeight: 700,
        whiteSpace: 'nowrap',
        opacity: fade,
        transform: `translateY(${(1 - rise) * toastSpec.rise}px)`,
        ...style,
      }}
    >
      {glyph ? <Glyph code={glyph} size={toastSpec.glyph} color={ink} /> : null}
      <span>{text}</span>
      {action ? (
        <Button variant="quiet" size="sm" onPress={action.onPress} style={{ height: 28, color: 'var(--isla-accent)' }}>
          {action.label}
        </Button>
      ) : null}
    </div>
  );
}

// A toast queue of one in story time: `show({text, glyph, tone, action})`
// stamps it with the clock; it is shown until its dwell ends.
export function useToast() {
  const { time } = useClock();
  const [toast, setToast] = useState(null);
  const dwell = toast?.action ? toastSpec.actionDwell : toastSpec.dwell;
  const shown = Boolean(toast) && time - toast.at < dwell;
  return {
    toast,
    shown,
    show: (t) => setToast({ ...t, at: time }),
    dismiss: () => setToast((t) => t && { ...t, at: -99 }),
  };
}
