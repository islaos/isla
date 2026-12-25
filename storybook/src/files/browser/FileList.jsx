// The list view: a header (Name, Size, Modified, or Deleted in the Trash and Used in Recent) over 40 px rows with the kind's glyph, the name or its rename field, the size or item count and the date.
import { Press } from '../../calendar/parts/Press.jsx';
import { countOf, dateOf, sizeOf } from '../data/format.js';
import { listSpec } from '../data/layout.js';
import { nameOfPath } from '../data/tree.js';
import { itemProps } from '../parts/item-events.js';
import { KindIcon } from '../parts/KindIcon.jsx';
import { RenameField } from './RenameField.jsx';

const cell = {
  fontSize: listSpec.meta,
  color: 'var(--isla-inkDim)',
  textAlign: 'right',
  fontVariantNumeric: 'tabular-nums',
  whiteSpace: 'nowrap',
  flex: 'none',
};

function Header({ path }) {
  const s = listSpec;
  const date = path === 'trash' ? 'Deleted' : path === 'recent' ? 'Used' : 'Modified';
  return (
    <div
      role="row"
      style={{
        display: 'flex',
        alignItems: 'center',
        gap: 12,
        height: s.header,
        padding: `0 16px 0 ${s.iconX + s.icon + 12}px`,
        fontSize: 11,
        fontWeight: 600,
        color: 'var(--isla-inkFaint)',
        borderBottom: '1px solid var(--isla-line)',
      }}
    >
      <span role="columnheader" style={{ flex: 1 }}>
        Name
      </span>
      <span role="columnheader" style={{ ...cell, width: s.size, fontSize: 11, color: 'inherit' }}>
        Size
      </span>
      <span role="columnheader" style={{ ...cell, width: s.date, fontSize: 11, color: 'inherit' }}>
        {date}
      </span>
    </div>
  );
}

function Name({ item, st, list, act }) {
  if (st.renaming === item.id)
    return <RenameField text={st.renameText} siblings={list} self={item.id} selected={st.renameSelect} act={act} />;
  return (
    <span style={{ display: 'flex', alignItems: 'baseline', gap: 8, minWidth: 0 }}>
      <span style={{ fontSize: listSpec.name, whiteSpace: 'nowrap', overflow: 'hidden', textOverflow: 'ellipsis' }}>
        {item.name}
      </span>
      {item.folder ? (
        <span
          style={{
            fontSize: 12,
            color: 'var(--isla-inkFaint)',
            whiteSpace: 'nowrap',
            overflow: 'hidden',
            textOverflow: 'ellipsis',
          }}
        >
          in {nameOfPath(item.folder)}
        </span>
      ) : null}
    </span>
  );
}

function FileRow({ item, index, st, list, act, path }) {
  const s = listSpec;
  const drop = st.drag?.over === item.id;
  const selected = st.selected.includes(item.id);
  const date = path === 'trash' ? item.deleted : item.modified;
  return (
    <Press
      kind="row"
      radius={s.radius}
      face={drop ? 'var(--isla-accentTint)' : 'transparent'}
      selected={selected && !drop}
      forced={st.hover === item.id ? { hover: true } : undefined}
      {...itemProps(item, index, st, act)}
      style={{
        height: s.row,
        boxShadow: drop ? 'inset 0 0 0 2px var(--isla-accent)' : undefined,
        opacity: st.drag?.ids?.includes(item.id) ? 0.5 : 1,
      }}
    >
      <span
        style={{ display: 'flex', alignItems: 'center', gap: 12, height: '100%', padding: `0 16px 0 ${s.iconX}px` }}
      >
        <KindIcon item={item} size={s.icon} />
        <span style={{ flex: 1, minWidth: 0 }}>
          <Name item={item} st={st} list={list} act={act} />
        </span>
        <span style={{ ...cell, width: s.size }}>
          {item.kind === 'folder' ? countOf(item.items ?? 0) : sizeOf(item.size)}
        </span>
        <span style={{ ...cell, width: s.date }}>{dateOf(date)}</span>
      </span>
    </Press>
  );
}

// `items` (shown), `state`, `act`, `height`.
export function FileList({ items, state: st, act, height }) {
  return (
    <div style={{ position: 'absolute', inset: 0 }}>
      <Header path={st.path} />
      <div
        role="listbox"
        aria-multiselectable="true"
        aria-label={nameOfPath(st.path)}
        style={{
          height: height - listSpec.header,
          overflow: 'hidden',
          padding: `${listSpec.inset}px 0`,
          boxSizing: 'border-box',
        }}
      >
        {items.map((item, i) => (
          <FileRow key={item.id} item={item} index={i} st={st} list={items} act={act} path={st.path} />
        ))}
      </div>
    </div>
  );
}
