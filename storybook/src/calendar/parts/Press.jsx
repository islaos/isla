// A pressable surface for any content (an event block, a file row, a tile): the kit's press scale, hover and press fills and focus ring around whatever it holds.
import { FocusRing, StateFills, bare } from '../../kit/core/Layers.jsx';
import { mergeHandlers, usePressable } from '../../kit/core/use-press.js';

// `kind` picks the press scale (row, tile, capsule, circle); `radius`;
// `face` the resting background; `selected` keeps the `selected` fill;
// `onPress`, `onContextMenu`, `onDoubleClick` and any aria props pass on.
export function Press({
  kind = 'row',
  radius = 10,
  face = 'transparent',
  selected = false,
  forced,
  onPress,
  children,
  style,
  ...rest
}) {
  const { handlers, look } = usePressable({ forced }, kind);
  return (
    <button
      type="button"
      onClick={onPress}
      {...mergeHandlers(handlers, rest)}
      style={{
        ...bare,
        position: 'relative',
        display: 'block',
        width: '100%',
        textAlign: 'left',
        borderRadius: radius,
        background: selected ? 'var(--isla-selected)' : face,
        color: 'var(--isla-ink)',
        cursor: 'pointer',
        transform: `scale(${look.scale})`,
        ...style,
      }}
    >
      <StateFills hover={look.hover} press={look.press} radius={radius} />
      <div style={{ position: 'relative', height: '100%' }}>{children}</div>
      <FocusRing level={look.focus} radius={radius} offset={1} />
    </button>
  );
}
