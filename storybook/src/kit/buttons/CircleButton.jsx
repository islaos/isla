// The round icon button (shell/ui/CircleButton.qml): default, quiet, solid, on, toggled and dim faces, a level ring, a badge slot and the press spring.
import { Glyph } from '../../pill/content/bits.jsx';
import { FocusRing, StateFills, bare } from '../core/Layers.jsx';
import { useSpring } from '../core/use-track.js';
import { mergeHandlers, usePressable } from '../core/use-press.js';

// Faces and glyph inks per variant (CircleButton.qml:31-47):
// default on `fill`; quiet with no face until hover; solid in `ink` with a
// `sheet` glyph; on in the accent; toggled in the accent glyph with a 4 px
// dot under it; dim with `fillPress` and an inkDim glyph.
export const circleVariants = {
  default: { face: 'var(--isla-fill)', ink: 'var(--isla-ink)' },
  quiet: { face: 'transparent', ink: 'var(--isla-ink)' },
  solid: { face: 'var(--isla-ink)', ink: 'var(--isla-sheet)' },
  on: { face: 'var(--isla-accent)', ink: 'var(--isla-inkOnAccent)' },
  toggled: { face: 'transparent', ink: 'var(--isla-accent)', dot: true },
  dim: { face: 'var(--isla-fillPress)', ink: 'var(--isla-inkDim)' },
};

// CircleButton.qml:98-120: a 2.5 px accent arc from 12 o'clock, its
// length the level, on a 0.32 / 0.86 spring.
function LevelRing({ size, level }) {
  const shown = useSpring(level, { response: 0.32, dampingFraction: 0.86, epsilon: 0.001 });
  const r = size / 2 - 1.25;
  const c = 2 * Math.PI * r;
  return (
    <svg
      width={size}
      height={size}
      aria-hidden="true"
      style={{ position: 'absolute', inset: 0, transform: 'rotate(-90deg)' }}
    >
      <circle
        cx={size / 2}
        cy={size / 2}
        r={r}
        fill="none"
        stroke="var(--isla-accent)"
        strokeWidth={2.5}
        strokeLinecap="round"
        strokeDasharray={`${Math.max(0, shown) * c} ${c}`}
      />
    </svg>
  );
}

// `glyph` (a codepoint), `label` (its accessible name, required), `size`
// (40), `variant`, `level` (0..1, a ring), `badge` (any node at the top
// right), `disabled`, `forced` states, `onPress`.
export function CircleButton({
  glyph,
  label,
  size = 40,
  variant = 'default',
  level,
  badge,
  disabled = false,
  forced,
  onPress,
  style,
  ...rest
}) {
  const v = circleVariants[variant];
  const { handlers, look } = usePressable({ disabled, forced }, 'circle');
  const ring = variant === 'solid' ? look.hover : 0;
  return (
    <button
      type="button"
      aria-label={label}
      aria-pressed={variant === 'on' || variant === 'toggled' ? true : undefined}
      disabled={disabled}
      onClick={onPress}
      {...mergeHandlers(handlers, rest)}
      style={{
        ...bare,
        width: size,
        height: size,
        flex: 'none',
        borderRadius: '50%',
        background: v.face,
        display: 'inline-flex',
        alignItems: 'center',
        justifyContent: 'center',
        opacity: disabled ? 0.34 : 1,
        cursor: disabled ? 'default' : 'pointer',
        transform: `scale(${look.scale})`,
        ...style,
      }}
    >
      {variant === 'solid' ? null : <StateFills hover={look.hover} press={look.press} radius="50%" />}
      {ring > 0.001 ? (
        <span
          aria-hidden="true"
          style={{
            position: 'absolute',
            inset: -2,
            borderRadius: '50%',
            border: '2px solid var(--isla-fillHover)',
            opacity: ring,
          }}
        />
      ) : null}
      {level != null ? <LevelRing size={size} level={level} /> : null}
      <Glyph code={glyph} size={Math.round(size * 0.43)} color={v.ink} style={{ position: 'relative' }} />
      {v.dot ? (
        <span
          aria-hidden="true"
          style={{
            position: 'absolute',
            left: '50%',
            top: size - 7,
            width: 4,
            height: 4,
            marginLeft: -2,
            borderRadius: 2,
            background: 'var(--isla-accent)',
          }}
        />
      ) : null}
      {badge ? <span style={{ position: 'absolute', top: -4, right: -6 }}>{badge}</span> : null}
      <FocusRing level={look.focus} radius={size / 2} />
    </button>
  );
}
