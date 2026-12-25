// The two questions Files asks before something cannot come back: delete one item forever (from the Trash) and empty the Trash, each with Cancel and a destructive answer.
import { Button } from '../../kit/buttons/Button.jsx';
import { glyphs } from '../../kit/core/glyphs.js';
import { Glyph } from '../../pill/content/bits.jsx';

// DeskOps.qml:131-139 `Delete “NAME” forever?`, "This cannot be undone.",
// Delete; "Empty the Trash?". Proposed: an overlay card 360 wide, radius
// 24, padding 16, the danger glyph on its tint, Cancel focused first so
// a stray Enter keeps the files.
export const dialogSpec = { width: 360, radius: 24, pad: 16, disc: 36 };

export function Confirm({ title, body, answer, onAnswer, onCancel }) {
  const s = dialogSpec;
  return (
    <div
      role="alertdialog"
      aria-label={title}
      style={{
        width: s.width,
        boxSizing: 'border-box',
        padding: s.pad,
        borderRadius: s.radius,
        background: 'var(--isla-overlay)',
        border: '1px solid var(--isla-line)',
        boxShadow: '0 12px 32px var(--isla-shadow)',
        display: 'grid',
        gap: 14,
      }}
    >
      <div style={{ display: 'flex', gap: 12, alignItems: 'flex-start', padding: '0 4px' }}>
        <span
          style={{
            width: s.disc,
            height: s.disc,
            borderRadius: s.disc / 2,
            background: 'var(--isla-dangerTint)',
            display: 'grid',
            placeItems: 'center',
            flex: 'none',
          }}
        >
          <Glyph code={glyphs.trash} size={18} color="var(--isla-danger)" />
        </span>
        <span style={{ display: 'grid', gap: 4, minWidth: 0 }}>
          <h2 style={{ margin: 0, fontSize: 15, fontWeight: 700, overflowWrap: 'anywhere' }}>{title}</h2>
          <span style={{ fontSize: 13, lineHeight: 1.45, color: 'var(--isla-inkDim)' }}>{body}</span>
        </span>
      </div>
      <div style={{ display: 'flex', justifyContent: 'flex-end', gap: 8 }}>
        <Button size="sm" variant="quiet" onPress={onCancel} autoFocus>
          Cancel
        </Button>
        <Button size="sm" variant="destructive" onPress={onAnswer}>
          {answer}
        </Button>
      </div>
    </div>
  );
}

// `sheet` {kind: 'forever', ids} or {kind: 'empty', count}; `names`.
export function ForeverSheet({ sheet, names, act = {} }) {
  if (sheet.kind === 'empty') {
    return (
      <Confirm
        title="Empty the Trash?"
        body={`${sheet.count === 1 ? 'The item' : `All ${sheet.count} items`} in the Trash will be deleted forever. This cannot be undone.`}
        answer="Empty Trash"
        onAnswer={act.confirmEmpty}
        onCancel={act.closeSheet}
      />
    );
  }
  const title = names.length === 1 ? `Delete “${names[0]}” forever?` : `Delete ${names.length} items forever?`;
  return (
    <Confirm
      title={title}
      body="This cannot be undone."
      answer="Delete"
      onAnswer={act.confirmForever}
      onCancel={act.closeSheet}
    />
  );
}
