// Language: a search over the languages, each in its own name, one chosen.
import { SearchField } from '../../kit';
import { PickList } from '../parts/PickList.jsx';
import { languages } from '../data/fixtures.js';

export function Language({ st, set }) {
  const q = st.langQuery.toLowerCase();
  const items = languages
    .filter((l) => !q || `${l.name} ${l.local}`.toLowerCase().includes(q))
    .map((l) => ({ id: l.id, title: l.local, detail: l.name }));
  return (
    <>
      <SearchField
        value={st.langQuery}
        onChange={(v) => set({ langQuery: v })}
        placeholder="Search languages"
        label="Search languages"
      />
      <div style={{ height: 12 }} />
      <PickList
        items={items}
        value={st.language}
        onPick={(id) => set({ language: id })}
        label="Languages"
        density="setting"
        height={420}
        empty="No language matches that."
      />
    </>
  );
}
