// Time zone: regions on the left, the cities of one on the right, a search across all of them, and the local time the choice gives.
import { SearchField } from '../../kit';
import { PickList } from '../parts/PickList.jsx';
import { regions, zones } from '../data/fixtures.js';

const utc = 17.5;
export function clockOf(off) {
  const h = (((utc + off) % 24) + 24) % 24;
  return `${String(Math.floor(h)).padStart(2, '0')}:${String(Math.round((h % 1) * 60)).padStart(2, '0')}`;
}
export const gmt = (off) => `GMT${off < 0 ? '' : '+'}${off % 1 ? off.toFixed(1) : off}`;

export function TimeZone({ st, set }) {
  const q = st.zoneQuery.toLowerCase();
  const list = zones.filter((z) => (q ? `${z.city} ${z.id}`.toLowerCase().includes(q) : z.region === st.region));
  const items = list.map((z) => ({
    id: z.id,
    title: z.city,
    detail: `${z.id.split('/')[0]}, ${gmt(z.off)}`,
    trailing: (
      <span style={{ fontSize: 13, color: 'var(--isla-inkDim)', fontVariantNumeric: 'tabular-nums' }}>
        {clockOf(z.off)}
      </span>
    ),
  }));
  const zone = zones.find((z) => z.id === st.zone);
  return (
    <>
      <SearchField
        value={st.zoneQuery}
        onChange={(v) => set({ zoneQuery: v })}
        placeholder="Search for a city"
        label="Search time zones"
      />
      <div style={{ display: 'flex', gap: 16, marginTop: 12 }}>
        <div style={{ width: 168, flex: 'none' }}>
          <PickList
            items={regions.map((r) => ({ id: r, title: r }))}
            value={q ? null : st.region}
            onPick={(r) => set({ region: r, zoneQuery: '' })}
            label="Regions"
            density="setting"
            height={300}
          />
        </div>
        <div style={{ flex: 1, minWidth: 0 }}>
          <PickList
            items={items}
            value={st.zone}
            onPick={(id) => set({ zone: id })}
            label="Cities"
            density="setting"
            height={300}
            empty="No city matches that."
          />
        </div>
      </div>
      <p style={{ margin: '16px 0 0', fontSize: 13, color: 'var(--isla-inkDim)' }}>
        Your clock will read <strong style={{ color: 'var(--isla-ink)' }}>{clockOf(zone.off)}</strong> in {zone.city} (
        {gmt(zone.off)}).
      </p>
    </>
  );
}
