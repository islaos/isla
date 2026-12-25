// Small marks the settings pages share: a keycap, a device's battery, a settings chip with its place number, and a theme swatch.
import { FocusRing, StateFills, bare } from '../../kit/core/Layers.jsx';
import { usePressable } from '../../kit/core/use-press.js';
import { useTween } from '../../kit/core/use-track.js';
import { Glyph } from '../../pill/content/bits.jsx';

// Keycap.qml: padding 4 8, radius 8, `fill`, inkDim, 11 bold. Each key
// of a combination is its own cap, 4 apart (proposed; today one cap
// holds "Super+Shift+O").
export function Keycap({ keys }) {
  return (
    <span aria-label={keys.join('+')} style={{ display: 'inline-flex', gap: 4 }}>
      {keys.map((k) => (
        <kbd
          key={k}
          aria-hidden="true"
          style={{
            padding: '3px 7px',
            borderRadius: 8,
            background: 'var(--isla-chip)',
            color: 'var(--isla-inkDim)',
            fontSize: 11,
            fontWeight: 700,
            fontFamily: 'inherit',
            boxShadow: 'inset 0 -1px 0 var(--isla-line)',
          }}
        >
          {k}
        </kbd>
      ))}
    </span>
  );
}

// BatteryMark.qml: a 24 x 12 outline (1.5 px inkDim, radius 4), the fill
// inset 1.5 px in `success` (proposed: `warning` under 20%), a 2 x 4 cap,
// the value 4.2 digits wide, right aligned.
export function BatteryMark({ level }) {
  const tone = level < 0.2 ? 'warning' : 'success';
  return (
    <span
      aria-label={`Battery ${Math.round(level * 100)}%`}
      style={{ display: 'inline-flex', alignItems: 'center', gap: 6 }}
    >
      <span
        aria-hidden="true"
        style={{
          position: 'relative',
          width: 24,
          height: 12,
          borderRadius: 4,
          boxShadow: 'inset 0 0 0 1.5px var(--isla-inkDim)',
          boxSizing: 'border-box',
        }}
      >
        <span
          style={{
            position: 'absolute',
            left: 3,
            top: 3,
            bottom: 3,
            width: Math.max(1, 18 * level),
            borderRadius: 1.5,
            background: `var(--isla-${tone})`,
          }}
        />
        <span
          style={{
            position: 'absolute',
            right: -4,
            top: 4,
            width: 2,
            height: 4,
            borderRadius: '0 1px 1px 0',
            background: 'var(--isla-inkDim)',
          }}
        />
      </span>
      <span
        aria-hidden="true"
        style={{
          width: '4.2ch',
          textAlign: 'right',
          fontSize: 12,
          color: 'var(--isla-inkDim)',
          fontVariantNumeric: 'tabular-nums',
        }}
      >
        {Math.round(level * 100)}%
      </span>
    </span>
  );
}

// Chip.qml: 28 tall, padding 0 10, radius 14, 12 px, 5 between glyph and
// text; on, the accent tint with accent ink; `place` swaps the glyph for
// a 16 px accent disc with the number. Proposed: the tint fades 140 ms.
export function Chip({ label, glyph, on, place, faded, onPress }) {
  const { handlers, look } = usePressable({ disabled: !onPress }, 'capsule');
  const lit = useTween(Boolean(on));
  return (
    <button
      type="button"
      aria-pressed={onPress ? Boolean(on) : undefined}
      onClick={onPress}
      {...handlers}
      style={{
        ...bare,
        height: 28,
        padding: '0 10px',
        borderRadius: 14,
        display: 'inline-flex',
        alignItems: 'center',
        gap: 6,
        fontSize: 12,
        background: 'var(--isla-chip)',
        color: on ? 'var(--isla-accent)' : 'var(--isla-ink)',
        fontWeight: on ? 700 : 400,
        opacity: faded ? 0.4 : 1,
        transform: `scale(${look.scale})`,
        cursor: onPress ? 'pointer' : 'default',
      }}
    >
      <span
        aria-hidden="true"
        style={{ position: 'absolute', inset: 0, borderRadius: 14, background: 'var(--isla-accentTint)', opacity: lit }}
      />
      <StateFills hover={look.hover} press={look.press} radius={14} />
      {place ? (
        <span
          aria-label={`place ${place}`}
          style={{
            position: 'relative',
            width: 16,
            height: 16,
            borderRadius: 8,
            background: 'var(--isla-accent)',
            color: 'var(--isla-inkOnAccent)',
            fontSize: 10,
            fontWeight: 700,
            display: 'flex',
            alignItems: 'center',
            justifyContent: 'center',
          }}
        >
          {place}
        </span>
      ) : glyph ? (
        <Glyph code={glyph} size={14} color="currentColor" style={{ position: 'relative' }} />
      ) : null}
      <span style={{ position: 'relative' }}>{label}</span>
      <FocusRing level={look.focus} radius={14} />
    </button>
  );
}

// A theme's swatch: its sheet with the accent dot, 28 x 20, radius 6.
export function Swatch({ ground, accent }) {
  return (
    <span
      aria-hidden="true"
      style={{
        width: 28,
        height: 20,
        borderRadius: 6,
        background: `var(--isla-${ground})`,
        boxShadow: 'inset 0 0 0 1px var(--isla-line)',
        display: 'inline-flex',
        alignItems: 'center',
        justifyContent: 'center',
      }}
    >
      <span style={{ width: 8, height: 8, borderRadius: 4, background: `var(--isla-${accent})` }} />
    </span>
  );
}

// A row's coloured leading glyph in the kit Row's 28 px slot (Row draws
// its own `glyph` in inkDim; a connected network or device reads accent).
export function RowLead({ glyph, tint = 'ink' }) {
  return (
    <span
      aria-hidden="true"
      style={{ width: 28, height: 28, display: 'flex', alignItems: 'center', justifyContent: 'center' }}
    >
      <Glyph code={glyph} size={20} color={`var(--isla-${tint})`} />
    </span>
  );
}
