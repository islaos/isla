// Disk: every disk the machine has, what is on it, and why one cannot be chosen.
import { Blocked } from './run/Blocked.jsx';
import { Banner } from '../parts/Cards.jsx';
import { PickList } from '../parts/PickList.jsx';
import { disks, diskIssue } from '../data/fixtures.js';
import { disk as diskGlyph, usb } from '../data/steps.js';

export function Disk({ st, set }) {
  const shown = disks.filter((d) => !st.hide.includes(d.id));
  if (shown.every((d) => diskIssue(d))) return <Blocked kind="disk" onAction={() => set({ hide: [], disk: 'sda' })} />;
  const items = shown.map((d) => ({
    id: d.id,
    glyph: d.bus === 'USB' ? usb : diskGlyph,
    title: `${d.model}, ${d.size} GB`,
    detail: diskIssue(d) ?? `${d.bus}, ${d.note}`,
    disabled: Boolean(diskIssue(d)),
  }));
  return (
    <>
      <PickList
        items={items}
        value={st.disk}
        onPick={(id) => set({ disk: id, mode: 'erase', manual: null, wiped: [], sel: null })}
        label="Disks"
        height={290}
      />
      <Banner tone="note" style={{ marginTop: 16 }} title="Nothing changes yet.">
        The next step decides what happens on this disk, and you review every change before anything is written.
      </Banner>
    </>
  );
}
