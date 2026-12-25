// The card's foot. The greeter has the keyboard layout and one Power button (its menu opens from it); the lock has what it is holding back and Sleep, Restart and Shut down side by side.
import { Glyph } from '../../pill/content/bits.jsx';
import { glyphs } from '../../kit/core/glyphs.js';
import { FooterButton } from './FooterButton.jsx';
import { powerCopy } from './PowerMenu.jsx';

function LayoutChip({ layout, onPress }) {
  return (
    <button
      type="button"
      aria-label={`Keyboard layout ${layout}`}
      onClick={onPress}
      style={{
        all: 'unset',
        cursor: 'pointer',
        display: 'flex',
        alignItems: 'center',
        gap: 8,
        height: 28,
        padding: '0 10px',
        borderRadius: 14,
        background: 'var(--isla-fill)',
        fontSize: 12,
        fontWeight: 700,
        color: 'var(--isla-inkDim)',
      }}
    >
      <Glyph code={glyphs.keyboard} size={14} color="var(--isla-inkDim)" />
      {layout}
    </button>
  );
}

// `mode`, `layout`, `hidden` (notifications held back), `focus` (the id a
// still rings: 'power'), `onLayout`, `onPower(event)` (greeter), `onAction(id)`
// (lock).
export function Footer({ mode, layout, hidden, focus, onLayout, onPower, onAction }) {
  const left =
    mode === 'greeter' ? (
      <LayoutChip layout={layout} onPress={onLayout} />
    ) : (
      <span style={{ display: 'flex', alignItems: 'center', gap: 8, fontSize: 12, color: 'var(--isla-inkFaint)' }}>
        {hidden > 0 ? (
          <>
            <Glyph code={glyphs.bell} size={14} color="var(--isla-inkFaint)" />
            {hidden} {hidden === 1 ? 'notification' : 'notifications'} hidden
          </>
        ) : null}
      </span>
    );
  const ring = (id) => (focus === id ? { focus: true } : undefined);
  return (
    <div style={{ display: 'flex', alignItems: 'center', justifyContent: 'space-between', minHeight: 52 }}>
      {left}
      <div style={{ display: 'flex', gap: 4 }}>
        {mode === 'greeter' ? (
          <FooterButton
            glyph={glyphs.power}
            label="Power"
            onPress={onPower}
            forced={ring('power')}
            aria-haspopup="menu"
          />
        ) : (
          ['sleep', 'reboot', 'poweroff'].map((id) => (
            <FooterButton
              key={id}
              glyph={powerCopy[id].glyph}
              label={powerCopy[id].name}
              onPress={() => onAction(id)}
              forced={ring(id)}
            />
          ))
        )}
      </div>
    </div>
  );
}
