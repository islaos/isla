// The capsule button with a bold verb: primary on the accent, secondary on the chip (`fill` in dark, `overlay` with a hairline in light), quiet with no face, destructive on the danger colour.
import { Glyph } from '../../pill/content/bits.jsx';
import { FocusRing, StateFills, bare } from '../core/Layers.jsx';
import { mergeHandlers, usePressable } from '../core/use-press.js';

// PillButton.qml: md 36 high, padding 0 16, 13 bold; sm 32, 0 12, 12 bold;
// glyph 16, 8 from the label; the radius is half the height.
export const buttonSizes = {
  md: { height: 36, padX: 16, font: 13, glyph: 16, gap: 8 },
  sm: { height: 32, padX: 12, font: 12, glyph: 16, gap: 8 },
};

// Faces and inks. Solid faces hover by mixing 14% toward the ink
// (PillButton.qml:43); fill faces fade `fillHover` in over them.
export const buttonVariants = {
  primary: { face: 'var(--isla-accent)', ink: 'var(--isla-inkOnAccent)', solid: true },
  secondary: { face: 'var(--isla-chip)', ink: 'var(--isla-ink)', edge: true },
  quiet: { face: 'transparent', ink: 'var(--isla-ink)' },
  destructive: { face: 'var(--isla-danger)', ink: 'var(--isla-inkOnDanger)', solid: true },
};

function faceOf(v, hover) {
  if (!v.solid || hover <= 0.001) return v.face;
  return `color-mix(in srgb, ${v.face}, var(--isla-ink) ${(14 * hover).toFixed(2)}%)`;
}

// `variant`, `size`, a leading `glyph` and a `trailing` one (a pick list's
// chevron), `disabled` (0.34, no pointer), `forced` states for galleries.
export function Button({
  variant = 'secondary',
  size = 'md',
  glyph,
  trailing,
  disabled = false,
  forced,
  onPress,
  children,
  style,
  ...rest
}) {
  const s = buttonSizes[size];
  const v = buttonVariants[variant];
  const { handlers, look } = usePressable({ disabled, forced }, 'capsule');
  const radius = s.height / 2;
  return (
    <button
      type="button"
      disabled={disabled}
      onClick={onPress}
      {...mergeHandlers(handlers, rest)}
      style={{
        ...bare,
        display: 'inline-flex',
        alignItems: 'center',
        justifyContent: 'center',
        gap: s.gap,
        height: s.height,
        padding: `0 ${s.padX}px`,
        borderRadius: radius,
        background: faceOf(v, look.hover),
        boxShadow: v.edge ? 'inset 0 0 0 1px var(--isla-chipEdge)' : undefined,
        color: v.ink,
        fontSize: s.font,
        fontWeight: 700,
        whiteSpace: 'nowrap',
        opacity: disabled ? 0.34 : 1,
        cursor: disabled ? 'default' : 'pointer',
        transform: `scale(${look.scale})`,
        ...style,
      }}
    >
      <StateFills hover={v.solid ? 0 : look.hover} press={look.press} radius={radius} />
      {glyph ? <Glyph code={glyph} size={s.glyph} color={v.ink} style={{ position: 'relative' }} /> : null}
      <span style={{ position: 'relative' }}>{children}</span>
      {trailing ? <Glyph code={trailing} size={s.glyph} color={v.ink} style={{ position: 'relative' }} /> : null}
      <FocusRing level={look.focus} radius={radius} />
    </button>
  );
}
