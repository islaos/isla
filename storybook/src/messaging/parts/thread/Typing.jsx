// Someone typing: three dots rising in turn on story time (a 1.2 s cycle), inside an incoming bubble or as a line under a flat thread.
import { prefersReducedMotion } from '../../../kit/core/use-track.js';
import { chatMotion } from '../chat-spec.js';

// Each dot lifts 3 px and brightens a third of a cycle after the last.
export function TypingDots({ time, size = 6, color = 'var(--isla-inkDim)' }) {
  const still = prefersReducedMotion();
  return (
    <span
      aria-hidden="true"
      style={{ display: 'inline-flex', alignItems: 'center', gap: size * 0.6, height: size * 2.6 }}
    >
      {[0, 1, 2].map((i) => {
        const phase = (((time / chatMotion.typingPeriod - i / 6) % 1) + 1) % 1;
        const lift = still ? 0 : Math.max(0, Math.sin(phase * Math.PI * 2));
        return (
          <span
            key={i}
            style={{
              width: size,
              height: size,
              borderRadius: '50%',
              background: color,
              opacity: 0.45 + 0.55 * lift,
              transform: `translateY(${-3 * lift}px)`,
            }}
          />
        );
      })}
    </span>
  );
}

// The bubble form (WhatsApp, Telegram): dots in an incoming bubble.
export function TypingBubble({ time, who }) {
  return (
    <div role="status" aria-label={`${who} is typing`} style={{ display: 'flex', alignItems: 'center', gap: 8 }}>
      <span
        style={{
          display: 'inline-flex',
          alignItems: 'center',
          height: 36,
          padding: '0 14px',
          borderRadius: '18px 18px 18px 6px',
          background: 'var(--isla-raised)',
        }}
      >
        <TypingDots time={time} />
      </span>
    </div>
  );
}

// The line form (Slack, Discord): dots and "Name is typing" under the
// thread, 12 px inkDim.
export function TypingLine({ time, who }) {
  return (
    <div
      role="status"
      aria-label={`${who} is typing`}
      style={{
        display: 'flex',
        alignItems: 'center',
        gap: 8,
        height: 20,
        padding: '0 20px',
        fontSize: 12,
        color: 'var(--isla-inkDim)',
      }}
    >
      <TypingDots time={time} size={5} />
      <span>
        <b style={{ color: 'var(--isla-ink)' }}>{who}</b> is typing…
      </span>
    </div>
  );
}
