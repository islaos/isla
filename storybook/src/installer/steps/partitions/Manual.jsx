// Manual: the partition table to edit. Pick a row, then create, delete or change it; the page lists what still lacks before Next works.
import { Button, Row, glyphs } from '../../../kit';
import { Banner } from '../../parts/Cards.jsx';
import { PartBar } from '../../parts/PartBar.jsx';
import { diskById } from '../../data/fixtures.js';
import { changePart, createPart, deletePart, freeSpace, manualOf, resetManual } from '../../data/manual.js';
import { manualIssues } from '../../data/state.js';
import { Editor } from './Editor.jsx';

function Cells({ p }) {
  const cell = { fontSize: 12, color: 'var(--isla-inkDim)', width: 64, textAlign: 'right' };
  return (
    <span style={{ display: 'flex', gap: 16, alignItems: 'center' }}>
      <span style={{ ...cell, width: 56, textAlign: 'left' }}>{p.fs || 'free'}</span>
      <span style={{ ...cell, fontVariantNumeric: 'tabular-nums' }}>{p.size} GB</span>
      <span
        style={{
          ...cell,
          width: 56,
          textAlign: 'left',
          color: p.mount ? 'var(--isla-accent)' : 'var(--isla-inkFaint)',
          fontWeight: 700,
        }}
      >
        {p.mount || 'not used'}
      </span>
      {p.fresh ? <span style={{ fontSize: 11, fontWeight: 700, color: 'var(--isla-success)' }}>NEW</span> : null}
    </span>
  );
}

export function Manual({ st, set }) {
  const d = diskById(st.disk);
  const list = st.manual ?? manualOf(st.disk);
  const live = { ...st, manual: list };
  const free = freeSpace(st.disk, list);
  const part = list.find((p) => p.id === st.sel);
  const issues = manualIssues(list);
  const segs = [
    ...list.map((p) => ({ ...p, role: p.keep || p.fresh ? undefined : 'keep' })),
    ...(free > 0.05 ? [{ id: 'free', name: 'Free space', size: free, free: true }] : []),
  ];
  return (
    <>
      <PartBar segments={segs} total={d.size} selected={st.sel} label={`Partitions of ${d.model}`} />
      <div
        role="listbox"
        aria-label="Partitions"
        style={{ margin: '12px -6px 0', display: 'flex', flexDirection: 'column', gap: 2 }}
      >
        {list.map((p) => (
          <Row
            key={p.id}
            density="compact"
            title={p.name}
            trailing={<Cells p={p} />}
            selected={p.id === st.sel}
            onPress={() => set({ manual: list, sel: p.id })}
            role="option"
          />
        ))}
        {free > 0.05 ? (
          <Row
            density="setting"
            title="Free space"
            detail={`${free} GB not used`}
            onPress={() => set({ manual: list, sel: null })}
          />
        ) : null}
      </div>
      <div style={{ display: 'flex', gap: 8, margin: '12px 0' }}>
        <Button size="sm" glyph={glyphs.plus} disabled={free < 0.4} onPress={() => set(createPart(live))}>
          Create
        </Button>
        <Button size="sm" glyph={glyphs.close} disabled={!part} onPress={() => set(deletePart(live, part.id))}>
          Delete
        </Button>
        <Button size="sm" variant="quiet" glyph={glyphs.reload} onPress={() => set(resetManual(st))}>
          Reset
        </Button>
      </div>
      {part ? <Editor part={part} free={free} onChange={(patch) => set(changePart(live, part.id, patch))} /> : null}
      {issues.length ? (
        <Banner tone="warning" style={{ marginTop: 12 }} title="Before you can continue">
          {issues.join(' ')}
        </Banner>
      ) : null}
    </>
  );
}
