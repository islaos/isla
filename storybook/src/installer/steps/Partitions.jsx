// Partitions: the three ways to use the disk, each with its own page; the first two share the options below.
import { SegmentedControl } from '../../kit';
import { diskById } from '../data/fixtures.js';
import { Alongside } from './partitions/Alongside.jsx';
import { Erase } from './partitions/Erase.jsx';
import { Manual } from './partitions/Manual.jsx';
import { Options } from './partitions/Options.jsx';

const modes = [
  { value: 'erase', label: 'Erase disk and install' },
  { value: 'alongside', label: 'Install alongside' },
  { value: 'manual', label: 'Manual' },
];
const says = {
  erase: 'The simplest way. The whole disk becomes islaOS.',
  alongside: 'Keep the system you have and add islaOS next to it.',
  manual: 'Make and mount partitions yourself.',
};

export function Partitions({ st, set }) {
  const d = diskById(st.disk);
  const alongside = d.resizable;
  const pick = (mode) =>
    set({
      mode,
      ...(mode === 'manual' && !st.manual
        ? { manual: d.parts.map((p) => ({ ...p, mount: p.mount ?? '', keep: true })) }
        : {}),
    });
  const options = modes.filter((m) => m.value !== 'alongside' || alongside);
  return (
    <>
      <div style={{ display: 'flex', alignItems: 'center', gap: 16, marginBottom: 16 }}>
        <SegmentedControl label="How to use the disk" value={st.mode} onChange={pick} options={options} />
        <span style={{ fontSize: 13, color: 'var(--isla-inkDim)' }}>{says[st.mode]}</span>
      </div>
      {st.mode === 'erase' ? <Erase st={st} /> : null}
      {st.mode === 'alongside' ? <Alongside st={st} set={set} /> : null}
      {st.mode === 'manual' ? <Manual st={st} set={set} /> : null}
      {st.mode !== 'manual' ? <Options st={st} set={set} /> : null}
    </>
  );
}
