// A footer button (shell/lock/form/FooterButton.qml): 64 x 52, an 18 px glyph over an 11 px label, the fill under a pointer, the accent ring from the keyboard.
import { Glyph } from '../../pill/content/bits.jsx';
import { FocusRing, StateFills, bare } from '../../kit/core/Layers.jsx';
import { mergeHandlers, usePressable } from '../../kit/core/use-press.js';
import spec from '../session.spec.json';

const { footer } = spec;

// `glyph`, `label`, `onPress`, `forced` (a still's hover or focus),
// `disabled`.
export function FooterButton({ glyph, label, onPress, forced, disabled = false, ...rest }) {
  const { handlers, look } = usePressable({ disabled, forced }, 'row');
  return (
    <button
      type="button"
      disabled={disabled}
      onClick={onPress}
      {...mergeHandlers(handlers, rest)}
      style={{
        ...bare,
        width: footer.button[0],
        height: footer.button[1],
        borderRadius: footer.radius,
        display: 'grid',
        alignContent: 'center',
        justifyItems: 'center',
        gap: 4,
        color: 'var(--isla-ink)',
        opacity: disabled ? 0.34 : 1,
        transform: `scale(${look.scale})`,
      }}
    >
      <StateFills hover={look.hover} press={look.press} radius={footer.radius} />
      <Glyph code={glyph} size={footer.glyph} style={{ position: 'relative' }} />
      <span style={{ position: 'relative', fontSize: footer.label, color: 'var(--isla-inkDim)' }}>{label}</span>
      <FocusRing level={look.focus} radius={footer.radius} />
    </button>
  );
}
