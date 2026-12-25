// The empty state: a glyph in a soft disc, a title, one line on why, and the one action that fixes it; plus the compact Note for lists.

import { Glyph } from '../../pill/content/bits.jsx';
import { Button } from '../buttons/Button.jsx';

// Proposed (today the shell shows a bare 13 px inkDim line, e.g.
// Launcher.qml's Note): a 48 px disc in `fill` with a 22 px inkDim glyph,
// the title 15 bold ink 12 below it, the body 13 inkDim at 1.45 line
// height and at most 260 wide, the action 16 below as a secondary button.
export const emptySpec = {
  disc: 48,
  glyph: 22,
  title: 15,
  body: 13,
  lineHeight: 1.45,
  maxWidth: 260,
  gapDisc: 12,
  gapBody: 4,
  gapAction: 16,
  padY: 28,
};

export function EmptyState({ glyph, title, body, action, tone = 'neutral', compact = false }) {
  const s = emptySpec;
  const ink = tone === 'danger' ? 'var(--isla-danger)' : 'var(--isla-inkDim)';
  const disc = compact ? 36 : s.disc;
  return (
    <div
      role={tone === 'danger' ? 'alert' : undefined}
      style={{
        display: 'flex',
        flexDirection: 'column',
        alignItems: 'center',
        textAlign: 'center',
        padding: `${compact ? 16 : s.padY}px 16px`,
      }}
    >
      {glyph ? (
        <span
          aria-hidden="true"
          style={{
            width: disc,
            height: disc,
            borderRadius: '50%',
            background: tone === 'danger' ? 'var(--isla-dangerTint)' : 'var(--isla-fill)',
            display: 'flex',
            alignItems: 'center',
            justifyContent: 'center',
            marginBottom: s.gapDisc,
          }}
        >
          <Glyph code={glyph} size={compact ? 18 : s.glyph} color={ink} />
        </span>
      ) : null}
      <div style={{ fontSize: compact ? 14 : s.title, fontWeight: 700, color: 'var(--isla-ink)' }}>{title}</div>
      {body ? (
        <div
          style={{
            fontSize: s.body,
            lineHeight: s.lineHeight,
            color: 'var(--isla-inkDim)',
            maxWidth: s.maxWidth,
            marginTop: s.gapBody,
            textWrap: 'pretty',
          }}
        >
          {body}
        </div>
      ) : null}
      {action ? (
        <Button
          variant="secondary"
          size="sm"
          glyph={action.glyph}
          onPress={action.onPress}
          style={{ marginTop: s.gapAction }}
        >
          {action.label}
        </Button>
      ) : null}
    </div>
  );
}

// Launcher.qml's Note: 13 px inkDim at 1.5, 8 px above and below, 12 to
// the sides. For a short state line inside a list.
export function Note({ children }) {
  return (
    <p style={{ margin: 0, padding: '8px 12px', fontSize: 13, lineHeight: 1.5, color: 'var(--isla-inkDim)' }}>
      {children}
    </p>
  );
}
