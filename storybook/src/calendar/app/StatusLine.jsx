// The calendar's status line: how fresh the events are (synced, syncing with a bar, offline in warning) on the left, the keys worth knowing on the right.
import { glyphs } from '../../kit/core/glyphs.js';
import { LoadingBar } from '../../kit/feedback/Spinner.jsx';
import { Glyph } from '../../pill/content/bits.jsx';
import { KeyHints } from '../parts/KeyHints.jsx';

// calendar-final SPEC: a 30 px status line, 12 px inkDim.
export const statusSpec = { height: 30 };

const words = {
  ready: { glyph: glyphs.check, ink: 'var(--isla-inkFaint)', text: 'Synced 2 min ago, 2 accounts' },
  loading: { text: 'Syncing 2 accounts' },
  empty: { glyph: glyphs.check, ink: 'var(--isla-inkFaint)', text: 'Synced just now, 2 accounts' },
  offline: { glyph: glyphs.wifiOff, ink: 'var(--isla-warning)', text: 'Offline. Showing events synced at 09:58' },
  signedOut: { glyph: glyphs.alert, ink: 'var(--isla-inkFaint)', text: 'No accounts' },
};

const hints = {
  app: [
    ['N', 'New'],
    ['T', 'Today'],
    [['1', '2', '3'], 'Views'],
    ['Esc', 'Close'],
  ],
  selected: [
    ['E', 'Edit'],
    ['Del', 'Delete'],
    ['J', 'Join'],
    ['Esc', 'Deselect'],
  ],
};

export function StatusLine({ state }) {
  const w = words[state.load] ?? words.ready;
  return (
    <div
      style={{
        display: 'flex',
        alignItems: 'center',
        gap: 10,
        height: statusSpec.height,
        padding: '0 8px',
        fontSize: 12,
        color: 'var(--isla-inkDim)',
      }}
    >
      {state.load === 'loading' ? (
        <LoadingBar width={64} label="Syncing" />
      ) : (
        <Glyph code={w.glyph} size={14} color={w.ink} />
      )}
      <span role="status" style={{ flex: 1, color: state.load === 'offline' ? 'var(--isla-ink)' : undefined }}>
        {w.text}
      </span>
      <KeyHints hints={state.selected ? hints.selected : hints.app} />
    </div>
  );
}
