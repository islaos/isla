// A Power page button 80 px tall: the glyph over its bold name (and a key under it), on the fill, or on the accent while it is the chosen mode.
import { FocusRing, StateFills, bare } from '../../kit/core/Layers.jsx';
import { usePressable } from '../../kit/core/use-press.js';
import { useTween } from '../../kit/core/use-track.js';
import { Glyph } from '../../pill/content/bits.jsx';

// BigButton.qml: 80 high, radius 14, `fill`; a mode's glyph 20, 8 above
// its 13 bold name; a session button's glyph 4 above a 12 bold name and
// its key 11 inkFaint. Selected: `accent` with inkOnAccent, no hover;
// pressed scales to 0.97. Proposed: radius 16 (the tile family's) and
// the accent face fading in 160 ms as the mode moves.
export const bigButtonSpec = { height: 80, radius: 16, glyph: 20, gapMode: 8, gapSession: 4 };

// `glyph`, `title`, `keyHint`, `selected`, `tint` (the glyph's token),
// `compact` (a session button), `disabled`, `onPress`, extra props (the
// radio role for a mode) go to the button.
export function BigButton({
  glyph,
  title,
  keyHint,
  selected = false,
  tint,
  compact = false,
  disabled = false,
  onPress,
  ...rest
}) {
  const { handlers, look } = usePressable({ disabled }, 'tile');
  const lit = useTween(selected, 160);
  const ink = selected ? 'var(--isla-inkOnAccent)' : 'var(--isla-ink)';
  const s = bigButtonSpec;
  return (
    <button
      type="button"
      disabled={disabled}
      onClick={onPress}
      {...rest}
      {...handlers}
      style={{
        ...bare,
        flex: 1,
        minWidth: 0,
        height: s.height,
        borderRadius: s.radius,
        background: 'var(--isla-chip)',
        display: 'flex',
        flexDirection: 'column',
        alignItems: 'center',
        justifyContent: 'center',
        gap: compact ? s.gapSession : s.gapMode,
        opacity: disabled ? 0.34 : 1,
        transform: `scale(${look.scale})`,
        cursor: disabled ? 'default' : 'pointer',
      }}
    >
      <span
        aria-hidden="true"
        style={{
          position: 'absolute',
          inset: 0,
          borderRadius: s.radius,
          background: 'var(--isla-accent)',
          opacity: lit,
        }}
      />
      <StateFills hover={selected ? 0 : look.hover} press={look.press} radius={s.radius} />
      <Glyph
        code={glyph}
        size={s.glyph}
        color={selected ? ink : tint ? `var(--isla-${tint})` : ink}
        style={{ position: 'relative' }}
      />
      <span
        style={{ position: 'relative', fontSize: compact ? 12 : 13, fontWeight: 700, color: ink, whiteSpace: 'nowrap' }}
      >
        {title}
      </span>
      {keyHint ? (
        <span style={{ position: 'relative', fontSize: 11, color: selected ? ink : 'var(--isla-inkFaint)' }}>
          {keyHint}
        </span>
      ) : null}
      <FocusRing level={look.focus} radius={s.radius} />
    </button>
  );
}
