// The Viewer's head: the kind disc, the name and where it sits in the folder, and the round actions (Copy, Edit, Show in Files, Trash, Info, Close).
import { CircleButton } from '../../kit/buttons/CircleButton.jsx';
import { glyphs } from '../../kit/core/glyphs.js';
import { Glyph } from '../../pill/content/bits.jsx';
import { kindOf } from '../parts/KindIcon.jsx';

// ViewerFrame.qml:99-148: a 40 round icon on accentTint, the name 15
// bold, the position 12 inkDim, the actions 36 round. Proposed: the
// position names the folder ("3 of 10 in Trip to the coast"), Info is a
// toggle that reads as on while its panel shows, Trash sits apart from
// Close so a slip to the corner cannot delete.
export const headSpec = { disc: 40, glyph: 20, name: 15, meta: 12, action: 36, gap: 4 };

// `item`, `index` and `count` in the folder, `where`, `info`, `act`.
export function ViewerHead({ item, index, count, where, info, act = {} }) {
  const s = headSpec;
  const k = kindOf(item);
  const btn = (glyph, label, onPress, variant = 'quiet', key) => (
    <CircleButton
      key={label}
      glyph={glyph}
      label={key ? `${label} (${key})` : label}
      size={s.action}
      variant={variant}
      onPress={onPress}
    />
  );
  return (
    <div style={{ display: 'flex', alignItems: 'center', gap: 12, height: s.disc }}>
      <span
        aria-hidden="true"
        style={{
          display: 'grid',
          placeItems: 'center',
          width: s.disc,
          height: s.disc,
          flex: 'none',
          borderRadius: '50%',
          background: 'var(--isla-accentTint)',
        }}
      >
        <Glyph code={k.glyph} size={s.glyph} color="var(--isla-accent)" />
      </span>
      <span style={{ flex: 1, minWidth: 0, display: 'grid', gap: 1 }}>
        <span
          style={{
            fontSize: s.name,
            fontWeight: 700,
            color: 'var(--isla-ink)',
            whiteSpace: 'nowrap',
            overflow: 'hidden',
            textOverflow: 'ellipsis',
          }}
        >
          {item.name}
        </span>
        <span
          style={{ fontSize: s.meta, color: 'var(--isla-inkDim)', fontVariantNumeric: 'tabular-nums' }}
        >{`${index + 1} of ${count} in ${where}`}</span>
      </span>
      <span role="toolbar" aria-label="Picture actions" style={{ display: 'flex', alignItems: 'center', gap: s.gap }}>
        {btn(glyphs.copy, 'Copy', act.copy, 'quiet', 'Ctrl C')}
        {item.kind === 'image' ? btn(glyphs.pencil, 'Edit', act.edit, 'quiet', 'E') : null}
        {btn(glyphs.folder, 'Show in Files', act.showInFiles, 'quiet', 'F')}
        {btn(glyphs.information, 'Info', act.toggleInfo, info ? 'toggled' : 'quiet', 'I')}
        <span aria-hidden="true" style={{ width: 1, height: 20, margin: '0 6px', background: 'var(--isla-line)' }} />
        {btn(glyphs.trash, 'Move to Trash', act.trashOpen, 'quiet', 'Delete')}
        {btn(glyphs.close, 'Close', act.closeViewer, 'default', 'Esc')}
      </span>
    </div>
  );
}
