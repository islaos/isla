// Erase disk and install: what is on the disk now, what it becomes, and the warning that says the first is lost.
import { Banner } from '../../parts/Cards.jsx';
import { Legend, PartBar } from '../../parts/PartBar.jsx';
import { diskById } from '../../data/fixtures.js';

export function Erase({ st }) {
  const d = diskById(st.disk);
  const now = d.parts.length
    ? d.parts.map((p) => ({ ...p, role: 'keep', mount: '' }))
    : [{ id: 'e', name: 'Empty', size: d.size, free: true }];
  const root = +(d.size - 0.5 - st.swap).toFixed(1);
  const after = [
    { id: 'efi', name: 'EFI (/boot)', size: 0.5, mount: '/boot' },
    { id: 'root', name: `islaOS (/, ${st.fs})`, size: root, mount: '/' },
    ...(st.swap ? [{ id: 'sw', name: `Swap file`, size: st.swap, role: 'keep' }] : []),
  ];
  return (
    <>
      <Banner tone="danger" title={`Everything on ${d.model} will be erased.`}>
        All {d.parts.length || 'no'} partitions and the files on them are deleted when you press Install. You will see
        the full list first.
      </Banner>
      <h3 style={{ margin: '16px 0 8px', fontSize: 12, color: 'var(--isla-inkDim)' }}>Now</h3>
      <PartBar segments={now} total={d.size} label="The disk now" />
      <Legend segments={now} />
      <h3 style={{ margin: '16px 0 8px', fontSize: 12, color: 'var(--isla-inkDim)' }}>After the install</h3>
      <PartBar segments={after} total={d.size} label="The disk after the install" />
      <Legend segments={after} />
    </>
  );
}
