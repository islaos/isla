// The reaction chips under a message: emoji and count, mine in the accent tint, each one popping in story time when it lands (slack-final SPEC.md's 0.6, 1.12, 1 over 320 ms).
import { FocusRing, StateFills, bare } from '../../../kit/core/Layers.jsx';
import { curves, prefersReducedMotion } from '../../../kit/core/use-track.js';
import { usePressable } from '../../../kit/core/use-press.js';
import { Glyph } from '../../../pill/content/bits.jsx';
import { reactionSpec as s } from '../chat-spec.js';
import { chatGlyphs as g } from '../glyphs.js';

// The pop's scale `time` after `at`: up to 1.12 in the first half, home
// in the second; 1 before, after, or under reduced motion.
export function popAt(at, time) {
  if (at == null || prefersReducedMotion()) return 1;
  const k = (time - at) / (s.popMs / 1000);
  if (k < 0) return s.pop[0];
  if (k >= 1) return 1;
  const [a, b, c] = s.pop;
  return k < 0.5 ? a + (b - a) * curves.outCubic(k * 2) : b + (c - b) * curves.outCubic((k - 0.5) * 2);
}

function Chip({ r, time, onPress }) {
  const { handlers, look } = usePressable({ disabled: !onPress }, 'capsule');
  const pop = popAt(r.at, time);
  return (
    <button
      type="button"
      aria-pressed={Boolean(r.mine)}
      aria-label={`${r.e} ${r.n}${r.mine ? ', yours' : ''}`}
      onClick={onPress}
      {...handlers}
      style={{
        ...bare,
        display: 'inline-flex',
        alignItems: 'center',
        gap: 4,
        height: s.height,
        padding: '0 8px',
        borderRadius: s.radius,
        background: r.mine ? 'var(--isla-accentTint)' : 'var(--isla-chip)',
        boxShadow: r.mine ? 'inset 0 0 0 1px var(--isla-accent)' : 'none',
        fontSize: s.font,
        fontWeight: 700,
        color: r.mine ? 'var(--isla-accent)' : 'var(--isla-inkDim)',
        transform: `scale(${look.scale * pop})`,
        fontVariantNumeric: 'tabular-nums',
      }}
    >
      <StateFills hover={look.hover} press={look.press} radius={s.radius} />
      <FocusRing level={look.focus} radius={s.radius} />
      <span style={{ position: 'relative', fontSize: 14, lineHeight: 1 }}>{r.e}</span>
      <span style={{ position: 'relative' }}>{r.n}</span>
    </button>
  );
}

// `reactions` ([{e, n, mine, at}]), `time`, `onToggle(emoji)`, `onAdd`
// (the trailing add chip, shown only when the message is hovered).
export function Reactions({ reactions = [], time, onToggle, onAdd, adding = false, align = 'flex-start' }) {
  if (!reactions.length && !adding) return null;
  return (
    <div style={{ display: 'flex', flexWrap: 'wrap', gap: 4, justifyContent: align, marginTop: 4 }}>
      {reactions.map((r) => (
        <Chip key={r.e} r={r} time={time} onPress={onToggle ? () => onToggle(r.e) : undefined} />
      ))}
      {adding ? (
        <button
          type="button"
          aria-label="Add reaction"
          onClick={onAdd}
          style={{
            ...bare,
            width: 30,
            height: s.height,
            borderRadius: s.radius,
            background: 'var(--isla-chip)',
            display: 'inline-flex',
            alignItems: 'center',
            justifyContent: 'center',
          }}
        >
          <Glyph code={g.smile} size={15} color="var(--isla-inkDim)" />
        </button>
      ) : null}
    </div>
  );
}
