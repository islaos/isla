// Summary: every choice, the changes to the disk, and the one confirmation that destructive changes need before Install is possible.
import { Toggle } from '../../kit';
import { Banner } from '../parts/Cards.jsx';
import { diskById, languages, layouts, zones } from '../data/fixtures.js';
import { plan } from '../data/state.js';

function Line({ k, v }) {
  return (
    <div style={{ display: 'flex', gap: 16, padding: '7px 0', fontSize: 13 }}>
      <span style={{ width: 130, color: 'var(--isla-inkDim)' }}>{k}</span>
      <span style={{ flex: 1, fontWeight: 700 }}>{v}</span>
    </div>
  );
}

export function Summary({ st, set }) {
  const d = diskById(st.disk);
  const p = plan(st);
  const lang = languages.find((l) => l.id === st.language);
  const zone = zones.find((z) => z.id === st.zone);
  return (
    <>
      <div style={{ display: 'flex', gap: 20 }}>
        <div style={{ flex: 1, padding: '8px 16px', borderRadius: 20, background: 'var(--isla-raised)' }}>
          <Line k="Language" v={lang.local} />
          <Line k="Keyboard" v={layouts.find((l) => l.id === st.layout).name} />
          <Line k="Time zone" v={zone.city} />
          <Line k="Network" v={st.wifi ?? 'Offline'} />
          <Line k="Name" v={st.fullName} />
          <Line k="User" v={`${st.user} on ${st.host}`} />
          <Line k="Disk" v={`${d.model}, ${d.size} GB`} />
        </div>
        <div
          style={{
            flex: 1,
            padding: '12px 16px',
            borderRadius: 20,
            background: p.destructive ? 'var(--isla-dangerTint)' : 'var(--isla-raised)',
          }}
        >
          <h3 style={{ margin: '0 0 8px', fontSize: 13 }}>Changes to the disk</h3>
          <ul
            style={{
              margin: 0,
              paddingLeft: 18,
              display: 'flex',
              flexDirection: 'column',
              gap: 6,
              fontSize: 13,
              lineHeight: '18px',
            }}
          >
            {p.lines.map((l) => (
              <li key={l}>{l}</li>
            ))}
          </ul>
        </div>
      </div>
      {p.destructive ? (
        <Banner
          tone="danger"
          style={{ marginTop: 16 }}
          title="This cannot be undone."
          action={
            <Toggle
              checked={st.consent}
              onChange={(consent) => set({ consent })}
              label="I understand the disk will be erased"
            />
          }
        >
          Files on the disk are deleted when you press Install. I understand the disk will be changed this way.
        </Banner>
      ) : (
        <Banner tone="note" style={{ marginTop: 16 }} title="Nothing is deleted.">
          Your other system and its files stay as they are.
        </Banner>
      )}
    </>
  );
}
