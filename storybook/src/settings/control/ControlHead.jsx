// A Control center page's head: the back button (or the page's tinted glyph on the front page), the title over its line, and a trailing control.
import { Button } from '../../kit/buttons/Button.jsx';
import { CircleButton } from '../../kit/buttons/CircleButton.jsx';
import { Glyph } from '../../pill/content/bits.jsx';
import { g } from '../parts/glyphs-extra.js';

// ControlHead.qml: 40 tall; a 40 back circle, or a 40 accentTint disc
// with the 20 px accent glyph; title 15 bold and its line 12 inkDim at
// x 56; `trailing` at the right edge.
export function ControlHead({ title, sub, glyph, onBack, trailing, look }) {
  return (
    <header style={{ height: 40, display: 'flex', alignItems: 'center', gap: 16, ...look }}>
      {onBack ? (
        <CircleButton glyph={g.back} label="Back to the Control center" size={40} variant="quiet" onPress={onBack} />
      ) : (
        <span
          aria-hidden="true"
          style={{
            width: 40,
            height: 40,
            borderRadius: 20,
            background: 'var(--isla-accentTint)',
            display: 'flex',
            alignItems: 'center',
            justifyContent: 'center',
            flex: 'none',
          }}
        >
          <Glyph code={glyph} size={20} color="var(--isla-accent)" />
        </span>
      )}
      <div style={{ flex: 1, minWidth: 0 }}>
        <h2 style={{ margin: 0, fontSize: 15, fontWeight: 700, lineHeight: '20px', color: 'var(--isla-ink)' }}>
          {title}
        </h2>
        <div
          style={{
            fontSize: 12,
            color: 'var(--isla-inkDim)',
            whiteSpace: 'nowrap',
            overflow: 'hidden',
            textOverflow: 'ellipsis',
          }}
        >
          {sub}
        </div>
      </div>
      {trailing}
    </header>
  );
}

// LayoutChip.qml: 32 tall, radius 16, `fill`, translate 16 and the
// layout's code 12 bold; a press steps to the next layout. Built on the
// kit's small secondary button, which has the same box.
export function LayoutChip({ code, onPress }) {
  return (
    <Button
      variant="secondary"
      size="sm"
      glyph={g.translate}
      aria-label={`Keyboard layout ${code}. Press for the next one`}
      onPress={onPress}
    >
      {code}
    </Button>
  );
}
