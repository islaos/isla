// The chat family's waiting and empty states: list and thread placeholders shaped like the real rows and bubbles, the empty pane with its Ctrl+K hint, and the offline line.
import { useClock } from '../../../clock/clock.js';
import { prefersReducedMotion } from '../../../kit/core/use-track.js';
import { RowPlaceholder } from '../../../kit/feedback/Spinner.jsx';
import { Glyph } from '../../../pill/content/bits.jsx';
import { chatGlyphs as g } from '../glyphs.js';

// The list while the page loads: rows at the chat row's 64 px with a
// 44 px round lead, so nothing moves when the chats land.
export function ListLoading({ rows = 7 }) {
  const widths = [
    [0.42, 0.78],
    [0.55, 0.62],
    [0.36, 0.7],
    [0.5, 0.5],
    [0.4, 0.74],
    [0.6, 0.58],
    [0.46, 0.66],
    [0.38, 0.6],
  ];
  return (
    <div role="status" aria-label="Loading chats" style={{ display: 'grid', gap: 2, padding: '0 6px' }}>
      {widths.slice(0, rows).map((w, i) => (
        <div key={i} style={{ borderRadius: 16, overflow: 'hidden' }}>
          <RowPlaceholder lead={44} lines={w} height={64} />
        </div>
      ))}
    </div>
  );
}

// The thread while it loads: bubble shapes on both sides, breathing.
export function ThreadLoading({ flat = false }) {
  const { time } = useClock();
  const breath = prefersReducedMotion() ? 0.5 : 0.5 + 0.5 * Math.sin((time * 2 * Math.PI) / 1.6);
  const shapes = [
    ['in', 0.42, 40],
    ['in', 0.3, 40],
    ['out', 0.46, 56],
    ['in', 0.36, 40],
    ['out', 0.28, 40],
    ['in', 0.5, 56],
  ];
  return (
    <div
      role="status"
      aria-label="Loading messages"
      style={{ display: 'grid', gap: 10, padding: '18px 22px', opacity: 0.6 + 0.4 * breath }}
    >
      {shapes.map(([side, w, h], i) => (
        <div
          key={i}
          style={{
            display: 'flex',
            gap: 10,
            justifyContent: side === 'out' && !flat ? 'flex-end' : 'flex-start',
            alignItems: 'flex-start',
          }}
        >
          {flat ? (
            <span style={{ width: 36, height: 36, borderRadius: 10, background: 'var(--isla-fill)', flex: 'none' }} />
          ) : null}
          <span style={{ width: `${w * 100}%`, height: h, borderRadius: 18, background: 'var(--isla-fill)' }} />
        </div>
      ))}
    </div>
  );
}

// layout.css's empty pane, made a little more useful: the app's glyph,
// what to do, and the two keys that get there.
export function EmptyPane({
  glyph,
  title = 'No chat open',
  keys = [
    ['Ctrl K', 'find a chat'],
    ['↑ ↓', 'walk the list'],
  ],
}) {
  return (
    <div
      style={{
        height: '100%',
        display: 'flex',
        flexDirection: 'column',
        alignItems: 'center',
        justifyContent: 'center',
        gap: 14,
        color: 'var(--isla-inkDim)',
      }}
    >
      <span
        aria-hidden="true"
        style={{
          width: 64,
          height: 64,
          borderRadius: 22,
          background: 'var(--isla-fill)',
          display: 'flex',
          alignItems: 'center',
          justifyContent: 'center',
        }}
      >
        <Glyph code={glyph} size={30} color="var(--isla-inkDim)" />
      </span>
      <div style={{ fontSize: 15, fontWeight: 700, color: 'var(--isla-ink)' }}>{title}</div>
      <div style={{ display: 'grid', gap: 6, justifyItems: 'center' }}>
        {keys.map(([k, what]) => (
          <div key={k} style={{ fontSize: 13 }}>
            <kbd
              style={{
                fontFamily: 'inherit',
                fontSize: 12,
                fontWeight: 700,
                color: 'var(--isla-ink)',
                background: 'var(--isla-fill)',
                borderRadius: 8,
                padding: '3px 8px',
                marginRight: 8,
              }}
            >
              {k}
            </kbd>
            {what}
          </div>
        ))}
      </div>
    </div>
  );
}

// One line over the list when the page lost its connection (proposed):
// warning tint, what still works and when it retries.
export function OfflineLine({ text = 'Offline. Messages send when the connection is back.' }) {
  return (
    <div
      role="status"
      style={{
        display: 'flex',
        alignItems: 'center',
        gap: 8,
        margin: '0 12px 8px',
        padding: '8px 12px',
        borderRadius: 14,
        background: 'var(--isla-warningTint)',
        color: 'var(--isla-ink)',
        fontSize: 12.5,
        lineHeight: 1.35,
      }}
    >
      <Glyph code={g.wifiOff} size={16} color="var(--isla-warning)" />
      <span>{text}</span>
    </div>
  );
}
