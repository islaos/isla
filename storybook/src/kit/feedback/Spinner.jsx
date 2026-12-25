// Loading feedback in story time: the spinner arc, the indeterminate LoadingBar (shell/control/states/LoadingBar.qml) and the row placeholder shaped like the content it stands for.
import { useClock } from '../../clock/clock.js';
import { curves, prefersReducedMotion } from '../core/use-track.js';

// Proposed: a 270 degree arc in the accent over a `fill` track, one turn
// per 0.9 s, linear; under reduced motion it stands still.
export const spinnerSpec = { turn: 0.9, arc: 0.75, stroke: 2.5 };

export function Spinner({ size = 20, label = 'Loading', color = 'var(--isla-accent)' }) {
  const { time } = useClock();
  const r = size / 2 - spinnerSpec.stroke / 2;
  const c = 2 * Math.PI * r;
  const turn = prefersReducedMotion() ? 0 : ((time / spinnerSpec.turn) % 1) * 360;
  return (
    <svg
      role="img"
      aria-label={label}
      width={size}
      height={size}
      style={{ transform: `rotate(${turn}deg)`, flex: 'none' }}
    >
      <circle
        cx={size / 2}
        cy={size / 2}
        r={r}
        fill="none"
        stroke="var(--isla-fill)"
        strokeWidth={spinnerSpec.stroke}
      />
      <circle
        cx={size / 2}
        cy={size / 2}
        r={r}
        fill="none"
        stroke={color}
        strokeWidth={spinnerSpec.stroke}
        strokeLinecap="round"
        strokeDasharray={`${spinnerSpec.arc * c} ${c}`}
      />
    </svg>
  );
}

// LoadingBar.qml: 4 high, radius 2, on `fill`; a 34% accent segment
// slides from minus its width to 3 times its width (just past the end)
// over 1.1 s OutCubic, looping. Under
// reduced motion the segment rests in the middle.
export const loadingBarSpec = { height: 4, segment: 0.34, loop: 1.1 };

export function LoadingBar({ width = 200, label = 'Loading' }) {
  const { time } = useClock();
  const s = loadingBarSpec;
  const seg = width * s.segment;
  const k = curves.outCubic((time % s.loop) / s.loop);
  const x = prefersReducedMotion() ? (width - seg) / 2 : -seg + k * 4 * seg;
  return (
    <div
      role="progressbar"
      aria-label={label}
      style={{
        width,
        height: s.height,
        borderRadius: s.height / 2,
        background: 'var(--isla-fill)',
        overflow: 'hidden',
        position: 'relative',
      }}
    >
      <span
        style={{
          position: 'absolute',
          top: 0,
          left: 0,
          width: seg,
          height: s.height,
          borderRadius: s.height / 2,
          background: 'var(--isla-accent)',
          transform: `translateX(${x}px)`,
        }}
      />
    </div>
  );
}

// A placeholder shaped like a list row (proposed): a lead square and two
// text bars at the real row's sizes, breathing between two fills, so the
// list does not jump when the content lands.
export function RowPlaceholder({ lead = 28, lines = [0.46, 0.7], height = 52 }) {
  const { time } = useClock();
  const breath = prefersReducedMotion() ? 0.5 : 0.5 + 0.5 * Math.sin((time * 2 * Math.PI) / 1.6);
  const bar = (w, h) => ({ width: `${w * 100}%`, height: h, borderRadius: h / 2, background: 'var(--isla-fill)' });
  return (
    <div
      aria-hidden="true"
      style={{ height, display: 'flex', alignItems: 'center', gap: 10, padding: '0 10px', opacity: 0.6 + 0.4 * breath }}
    >
      <span
        style={{ width: lead, height: lead, borderRadius: lead * 0.28, background: 'var(--isla-fill)', flex: 'none' }}
      />
      <span style={{ flex: 1, display: 'grid', gap: 7 }}>
        <span style={bar(lines[0], 10)} />
        <span style={bar(lines[1], 8)} />
      </span>
    </div>
  );
}
