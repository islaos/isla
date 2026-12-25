// Keyboard: the layouts in a list, and a field to try the choice before going on.
import { TextField, glyphs } from '../../kit';
import { PickList } from '../parts/PickList.jsx';
import { layouts } from '../data/fixtures.js';

export function Keyboard({ st, set }) {
  const items = layouts.map((l) => ({ id: l.id, title: l.name, detail: l.detail }));
  return (
    <>
      <PickList
        items={items}
        value={st.layout}
        onPick={(id) => set({ layout: id })}
        label="Keyboard layouts"
        density="setting"
        height={350}
      />
      <div style={{ marginTop: 20, padding: 16, borderRadius: 20, background: 'var(--isla-raised)' }}>
        <label style={{ display: 'block', marginBottom: 8, fontSize: 13, fontWeight: 700 }}>Try your keyboard</label>
        <TextField
          value={st.test}
          onChange={(v) => set({ test: v })}
          glyph={glyphs.keyboard}
          label="Type here to test the layout"
          placeholder="Type here, try your accents and symbols"
          clearable
        />
      </div>
    </>
  );
}
