// The Files sidebar: places by section (Home and Recent, Folders, Drives with the Trash, Google Drive with its backup mark, Devices), the current one lit, a drop target in the accent, and the Drive storage footer.
import { Glyph } from '../../pill/content/bits.jsx';
import { Press } from '../../calendar/parts/Press.jsx';
import { places } from '../data/tree.js';

// Sidebar.qml:130 on `raised`, radius 20; :158-169 section heads 30 high,
// 11 px inkFaint; PlaceRow.qml:63-104 rows 34 high (44 with a free-space
// line), inset 8, radius 10, the glyph 16 at x 10, the label 14; current
// on fillHover in medium, hover on fill, a drop target on the accent.
export const sidebarSpec = {
  radius: 20,
  head: 30,
  headText: 11,
  row: 34,
  rowTall: 44,
  inset: 8,
  rowRadius: 10,
  glyph: 16,
  glyphX: 10,
  label: 14,
};

// PlaceRow.qml:46-61 the backup mark by state.
const marks = {
  running: { glyph: 0xf0167, tint: 'accent', word: 'Backing up' },
  done: { glyph: 0xf0160, tint: 'inkFaint', word: 'Backed up' },
  signedOut: { glyph: 0xf0028, tint: 'danger', word: 'Signed out' },
  offline: { glyph: 0xf05aa, tint: 'warning', word: 'Offline' },
  uploadLimit: { glyph: 0xf051f, tint: 'warning', word: 'Upload limit reached' },
};

function PlaceRow({ place, current, drop, mark, onPress }) {
  const s = sidebarSpec;
  const tall = Boolean(place.free);
  const ink = drop ? 'var(--isla-inkOnAccent)' : 'var(--isla-ink)';
  const m = marks[mark];
  return (
    <div style={{ padding: `0 ${s.inset}px` }}>
      <Press
        kind="row"
        radius={s.rowRadius}
        face={drop ? 'var(--isla-accent)' : current ? 'var(--isla-fillHover)' : 'transparent'}
        onPress={onPress}
        data-drop={place.droppable === false ? undefined : place.path}
        data-place={place.id}
        aria-current={current ? 'page' : undefined}
        aria-label={m ? `${place.label}, ${m.word}` : place.label}
        style={{ height: tall ? s.rowTall : s.row }}
      >
        <span
          style={{ display: 'flex', alignItems: 'center', gap: 10, height: '100%', padding: `0 10px 0 ${s.glyphX}px` }}
        >
          <Glyph
            code={place.glyph}
            size={s.glyph}
            color={drop ? ink : current ? 'var(--isla-accent)' : 'var(--isla-inkDim)'}
          />
          <span style={{ flex: 1, minWidth: 0, display: 'grid' }}>
            <span
              style={{
                fontSize: s.label,
                fontWeight: current ? 500 : 400,
                color: ink,
                whiteSpace: 'nowrap',
                overflow: 'hidden',
                textOverflow: 'ellipsis',
              }}
            >
              {place.label}
            </span>
            {tall ? (
              <span style={{ fontSize: 11, color: drop ? ink : 'var(--isla-inkFaint)' }}>{place.free}</span>
            ) : null}
          </span>
          {m ? <Glyph code={m.glyph} size={14} color={`var(--isla-${m.tint})`} /> : null}
          {place.eject ? <Glyph code={0xf01ea} size={16} color={drop ? ink : 'var(--isla-inkDim)'} /> : null}
        </span>
      </Press>
    </div>
  );
}

function Head({ children }) {
  const s = sidebarSpec;
  return (
    <div
      style={{
        height: s.head,
        display: 'flex',
        alignItems: 'flex-end',
        padding: '0 0 6px 18px',
        boxSizing: 'border-box',
        fontSize: s.headText,
        fontWeight: 600,
        color: 'var(--isla-inkFaint)',
      }}
    >
      {children}
    </div>
  );
}

// Sidebar.qml:192-262: the account's storage, a 4 px bar and its legend.
function Usage() {
  return (
    <div style={{ padding: '0 18px 14px', display: 'grid', gap: 7, fontSize: 11, color: 'var(--isla-inkDim)' }}>
      <span style={{ fontSize: 12, color: 'var(--isla-ink)' }}>4.6 TB free of 5 TB</span>
      <span style={{ display: 'flex', height: 4, borderRadius: 2, overflow: 'hidden', background: 'var(--isla-fill)' }}>
        <span style={{ width: '6%', background: 'var(--isla-accent)' }} />
        <span style={{ width: '2%', background: 'var(--isla-warning)' }} />
      </span>
      <span style={{ display: 'flex', gap: 12 }}>
        {[
          ['accent', 'Drive'],
          ['warning', 'Mail and photos'],
        ].map(([t, w]) => (
          <span key={w} style={{ display: 'inline-flex', alignItems: 'center', gap: 5 }}>
            <span style={{ width: 6, height: 6, borderRadius: 3, background: `var(--isla-${t})` }} />
            {w}
          </span>
        ))}
      </span>
    </div>
  );
}

// `state` ({path, drag, drive, backup}), `act` ({go}).
export function Sidebar({ state: st, act = {} }) {
  const row = (p, mark) => (
    <PlaceRow
      key={p.id}
      place={p}
      current={st.path === p.path && !st.search}
      drop={st.drag?.over === p.id}
      mark={mark}
      onPress={() => act.go?.(p.path)}
    />
  );
  const driveMark = st.drive === 'ready' ? st.backup : st.drive;
  return (
    <nav
      aria-label="Places"
      style={{
        position: 'absolute',
        inset: 0,
        display: 'flex',
        flexDirection: 'column',
        borderRadius: sidebarSpec.radius,
        background: 'var(--isla-raised)',
        overflow: 'hidden',
      }}
    >
      <div style={{ flex: 1, paddingTop: 8 }}>
        {places.top.map((p) => row(p))}
        <Head>Folders</Head>
        {places.folders.map((p) => row(p))}
        <Head>Drives</Head>
        {places.drives.map((p) => row(p))}
        <Head>Google Drive</Head>
        {places.cloud.map((p) => row(p, driveMark))}
        <Head>Devices</Head>
        {places.devices.map((p) => row(p))}
      </div>
      <Usage />
    </nav>
  );
}
