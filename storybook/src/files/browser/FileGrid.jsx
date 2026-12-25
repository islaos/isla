// The grid view: one cell per item, the picture or the kind's glyph in a rounded ring, a 3 px accent ring when selected, the name on two lines elided in the middle, and the rename field in its place.
import { Press } from '../../calendar/parts/Press.jsx';
import { cellOf, frame, gridSpec } from '../data/layout.js';
import { nameOfPath } from '../data/tree.js';
import { itemProps, middleElide } from '../parts/item-events.js';
import { Thumb } from '../parts/KindIcon.jsx';
import { RenameField } from './RenameField.jsx';

// Proposed over FileGrid.qml: a selected name sits on the accent tint
// (today only the ring changes), so a selection reads at a glance even
// when the thumbnail is busy.
function Label({ item, st, list, act, selected }) {
  if (st.renaming === item.id)
    return (
      <RenameField text={st.renameText} siblings={list} self={item.id} center selected={st.renameSelect} act={act} />
    );
  return (
    <span style={{ display: 'flex', flexDirection: 'column', alignItems: 'center', gap: 1 }}>
      <span
        style={{
          maxWidth: '100%',
          padding: '1px 6px',
          borderRadius: 6,
          background: selected ? 'var(--isla-accentTint)' : 'transparent',
          fontSize: gridSpec.label,
          lineHeight: '16px',
          textAlign: 'center',
          display: '-webkit-box',
          WebkitLineClamp: 2,
          WebkitBoxOrient: 'vertical',
          overflow: 'hidden',
          overflowWrap: 'anywhere',
        }}
      >
        {middleElide(item.name)}
      </span>
      {item.folder ? (
        <span style={{ fontSize: 11, color: 'var(--isla-inkFaint)', whiteSpace: 'nowrap' }}>
          in {nameOfPath(item.folder)}
        </span>
      ) : null}
    </span>
  );
}

function Cell({ item, index, st, list, act }) {
  const g = gridSpec;
  const c = cellOf(index, frame.mainW);
  const selected = st.selected.includes(item.id);
  const drop = st.drag?.over === item.id;
  const ring = selected || drop ? `inset 0 0 0 ${g.selectedBorder}px var(--isla-accent)` : undefined;
  const lifted = st.drag?.ids?.includes(item.id);
  return (
    <div style={{ position: 'absolute', left: c.x, top: c.y, width: c.w, height: c.h, opacity: lifted ? 0.45 : 1 }}>
      <div
        style={{ position: 'absolute', left: c.ring.x - c.x, top: c.ring.y - c.y, width: c.ring.w, height: c.ring.h }}
      >
        <Press
          kind="tile"
          radius={g.ringRadius}
          face={drop ? 'var(--isla-accentTint)' : 'transparent'}
          forced={st.hover === item.id ? { hover: true } : undefined}
          {...itemProps(item, index, st, act)}
          style={{ height: '100%', boxShadow: ring }}
        >
          <span style={{ position: 'absolute', inset: g.thumbInset }}>
            <Thumb item={item} width={c.thumb.w} height={c.thumb.h} radius={g.thumbRadius} />
          </span>
        </Press>
      </div>
      <div style={{ position: 'absolute', left: 6, right: 6, top: c.ring.y - c.y + c.ring.h + g.labelGap }}>
        <Label item={item} st={st} list={list} act={act} selected={selected} />
      </div>
    </div>
  );
}

// `items`, `state`, `act`, `height`.
export function FileGrid({ items, state: st, act, height }) {
  return (
    <div
      role="listbox"
      aria-multiselectable="true"
      aria-orientation="horizontal"
      aria-label={nameOfPath(st.path)}
      style={{ position: 'absolute', inset: 0, height, overflow: 'hidden' }}
    >
      {items.map((item, i) => (
        <Cell key={item.id} item={item} index={i} st={st} list={items} act={act} />
      ))}
    </div>
  );
}
