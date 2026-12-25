// The states a group can be in besides ready: loading (the bar over row placeholders), an error line with its fix, and the compact empty state.
import { Button } from '../../kit/buttons/Button.jsx';
import { EmptyState } from '../../kit/feedback/EmptyState.jsx';
import { LoadingBar, RowPlaceholder } from '../../kit/feedback/Spinner.jsx';
import { Glyph } from '../../pill/content/bits.jsx';
import { g } from './glyphs-extra.js';

// ErrorLine.qml: the alert glyph and a 12 px danger line, 8 apart,
// wrapping, read out as an alert. Proposed: an error carries the one
// action that fixes it (Retry, Open settings) as a small quiet button at
// its end, since "what to do" is easier done than read.
export function ErrorLine({ text, action, style }) {
  if (!text) return null;
  return (
    <div role="alert" style={{ display: 'flex', alignItems: 'flex-start', gap: 8, padding: '6px 12px', ...style }}>
      <Glyph code={g.alert} size={16} color="var(--isla-danger)" style={{ marginTop: 1, flex: 'none' }} />
      <span style={{ flex: 1, fontSize: 12, lineHeight: '18px', color: 'var(--isla-danger)' }}>{text}</span>
      {action ? (
        <Button
          variant="quiet"
          size="sm"
          glyph={action.glyph}
          onPress={action.onPress}
          style={{ marginTop: -7, marginRight: -6 }}
        >
          {action.label}
        </Button>
      ) : null}
    </div>
  );
}

// LoadingBar.qml (4 px, a 34% accent segment, 1.1 s) with what it waits
// for in 12 px accent beside it (OthersGroup.qml's "Scanning").
export function LoadingLine({ label, width = 40 }) {
  return (
    <span style={{ display: 'inline-flex', alignItems: 'center', gap: 8 }}>
      <LoadingBar width={width} label={label} />
      <span style={{ fontSize: 12, color: 'var(--isla-accent)' }}>{label}</span>
    </span>
  );
}

// A group still loading: the bar under its caption, then `rows` row
// placeholders at the rows' real height, so nothing jumps when they land
// (proposed; today the bar stands alone and the rows push in).
export function LoadingRows({ label, rows = 3, height = 52 }) {
  return (
    <div aria-busy="true" style={{ display: 'grid' }}>
      <div style={{ padding: '4px 12px 8px' }}>
        <LoadingBar width={120} label={label} />
      </div>
      {Array.from({ length: rows }, (_, i) => (
        <RowPlaceholder key={i} height={height} lead={24} lines={[0.3 + 0.08 * (i % 3), 0.5 + 0.1 * (i % 2)]} />
      ))}
    </div>
  );
}

// A group with nothing in it: the kit's compact empty state.
export function EmptyGroup({ glyph, title, body, action }) {
  return <EmptyState compact glyph={glyph} title={title} body={body} action={action} />;
}
