// The live meeting's pulse: a ring that breathes out from a mark every 1.6 s in story time, or a steady 2 px ring under reduced motion.
import { prefersReducedMotion } from '../../kit/core/use-track.js';

// calendar-final SPEC (live): period 1.6 s, the ring grows 1 to 1.6 and
// fades 0.5 to 0, OutCubic; reduced motion keeps a 2 px ring.
export const pulseSpec = { period: 1.6, grow: 0.6, from: 0.5 };

export function Pulse({ time, size, radius = size / 2, color = 'var(--isla-success)', children }) {
  const reduced = prefersReducedMotion();
  const k = (time % pulseSpec.period) / pulseSpec.period;
  const e = 1 - (1 - k) ** 3;
  const ring = reduced
    ? { boxShadow: `0 0 0 2px ${color}` }
    : {
        border: `2px solid ${color}`,
        opacity: pulseSpec.from * (1 - e),
        transform: `scale(${1 + pulseSpec.grow * e})`,
      };
  return (
    <span
      style={{
        position: 'relative',
        display: 'inline-grid',
        placeItems: 'center',
        width: size,
        height: size,
        flex: 'none',
      }}
    >
      <span
        aria-hidden="true"
        style={{ position: 'absolute', inset: 0, borderRadius: radius, boxSizing: 'border-box', ...ring }}
      />
      {children}
    </span>
  );
}
