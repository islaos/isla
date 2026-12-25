// A 26 px chip (a parsed date, a guest, a filter): glyph and label on the fill, accent-tinted when on, with an optional remove button.
import { glyphs } from '../../kit/core/glyphs.js';
import { Glyph } from '../../pill/content/bits.jsx';
import { Press } from './Press.jsx';

// calendar-final SPEC (QuickAdd chips 26, guest chips 26): padding 0 10,
// 12 px semibold, glyph 14, radius 13.
export const chipSpec = { height: 26, radius: 13, padX: 10, text: 12, glyph: 14, gap: 6 };

function Face({ glyph, lead, label, on, tone }) {
  const ink = tone ? `var(--isla-${tone})` : on ? 'var(--isla-accent)' : 'var(--isla-ink)';
  return (
    <span
      style={{
        display: 'inline-flex',
        alignItems: 'center',
        gap: chipSpec.gap,
        height: chipSpec.height,
        padding: `0 ${chipSpec.padX}px`,
        fontSize: chipSpec.text,
        fontWeight: 600,
        whiteSpace: 'nowrap',
      }}
    >
      {lead}
      {glyph ? <Glyph code={glyph} size={chipSpec.glyph} color={ink} /> : null}
      <span style={{ color: on || tone ? ink : 'var(--isla-ink)' }}>{label}</span>
    </span>
  );
}

// `label`, `glyph` or `lead` (a node, an avatar), `on` (accent tint),
// `tone` (a token name for the ink), `onPress`, `onRemove`.
export function Chip({ label, glyph, lead, on = false, tone, onPress, onRemove, style }) {
  const face = tone ? `var(--isla-${tone}Tint)` : on ? 'var(--isla-accentTint)' : 'var(--isla-fill)';
  const body = <Face glyph={glyph} lead={lead} label={label} on={on} tone={tone} />;
  return (
    <span
      style={{
        display: 'inline-flex',
        alignItems: 'center',
        borderRadius: chipSpec.radius,
        background: face,
        ...style,
      }}
    >
      {onPress ? (
        <Press kind="capsule" radius={chipSpec.radius} onPress={onPress} aria-pressed={on} style={{ width: 'auto' }}>
          {body}
        </Press>
      ) : (
        body
      )}
      {onRemove ? (
        <Press
          kind="circle"
          radius={10}
          onPress={onRemove}
          aria-label={`Remove ${label}`}
          style={{ width: 20, height: 20, marginLeft: -6, marginRight: 3 }}
        >
          <span style={{ display: 'grid', placeItems: 'center', height: 20 }}>
            <Glyph code={glyphs.close} size={12} color="var(--isla-inkDim)" />
          </span>
        </Press>
      ) : null}
    </span>
  );
}
