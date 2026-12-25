// What the body shows for a Drive account that cannot list: signed out (Reconnect) or offline (Try again), with what this means for the backup underneath.
import { glyphs } from '../../kit/core/glyphs.js';
import { EmptyState } from '../../kit/feedback/EmptyState.jsx';
import { Glyph } from '../../pill/content/bits.jsx';
import { nameOfPath } from '../data/tree.js';

// DrivePanel.qml:44-56 (the copy) and :135 (one button). Proposed: the
// kit's EmptyState (neutral, as it has no warning tone yet), one line under it
// on the backup, which today goes quiet with no word on why.
export const driveSpec = { top: 0.22, note: 12, noteH: 32, noteR: 16, notePadX: 12 };

const states = {
  signedOut: (label) => ({
    tone: 'neutral',
    glyph: 0xf0164,
    title: `${label} is signed out`,
    body: "Google ended Isla's access, after a password change or when access is removed in your Google account. Your files in Drive are safe.",
    action: 'Reconnect',
    actionGlyph: 0xf02b6,
    backup: 'Backup is paused until you reconnect. Nothing is lost.',
  }),
  offline: (label) => ({
    tone: 'neutral',
    glyph: 0xf05aa,
    title: 'You are offline',
    body: `${label} lists again when the internet is back.`,
    action: 'Try again',
    actionGlyph: glyphs.reload,
    backup: 'Backup waits for the internet and resumes on its own.',
  }),
};

// `state` ({drive}), `act` ({reconnect, retry}).
export function DrivePanel({ state: st, act = {} }) {
  const s = states[st.drive]?.(nameOfPath('drive'));
  if (!s) return null;
  const press = st.drive === 'signedOut' ? act.reconnect : act.retry;
  return (
    <div
      role="status"
      style={{
        position: 'absolute',
        inset: 0,
        display: 'flex',
        flexDirection: 'column',
        alignItems: 'center',
        paddingTop: `${driveSpec.top * 100}%`,
        gap: 18,
      }}
    >
      <EmptyState
        tone={s.tone}
        glyph={s.glyph}
        title={s.title}
        body={s.body}
        action={{ label: s.action, glyph: s.actionGlyph, onPress: press }}
      />
      <span
        style={{
          display: 'inline-flex',
          alignItems: 'center',
          gap: 8,
          height: driveSpec.noteH,
          padding: `0 ${driveSpec.notePadX}px`,
          borderRadius: driveSpec.noteR,
          background: 'var(--isla-fill)',
          color: 'var(--isla-inkDim)',
          fontSize: driveSpec.note,
        }}
      >
        <Glyph code={0xf051f} size={14} color="var(--isla-inkDim)" />
        {s.backup}
      </span>
    </div>
  );
}
