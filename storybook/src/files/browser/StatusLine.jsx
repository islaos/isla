// The Files status line: how many items or what is selected and its size on the left, the keys for what is in hand on the right, and a bar while a folder is read.
import { LoadingBar } from '../../kit/feedback/Spinner.jsx';
import { KeyHints } from '../../calendar/parts/KeyHints.jsx';
import { summaryOf } from '../data/format.js';
import { frame } from '../data/layout.js';
import { nameOfPath } from '../data/tree.js';

// StatusLine.qml: 30 high, 12 px inkDim; "N items" or "N selected, SIZE"
// and the key hints Space Quick Look, Enter Open.
const hints = {
  none: [
    [['Ctrl', 'F'], 'Search'],
    [['Ctrl', 'Shift', 'N'], 'New folder'],
    [['Ctrl', '2'], 'List'],
  ],
  noneList: [
    [['Ctrl', 'F'], 'Search'],
    [['Ctrl', 'Shift', 'N'], 'New folder'],
    [['Ctrl', '1'], 'Grid'],
  ],
  browse: [
    [['Ctrl', 'F'], 'Search'],
    [['Ctrl', '2'], 'List'],
  ],
  browseList: [
    [['Ctrl', 'F'], 'Search'],
    [['Ctrl', '1'], 'Grid'],
  ],
  searchOnly: [[['Ctrl', 'F'], 'Search']],
  one: [
    ['Space', 'Look'],
    ['Enter', 'Open'],
    ['F2', 'Rename'],
    ['Del', 'Trash'],
  ],
  many: [
    ['Enter', 'Open'],
    [['Ctrl', 'C'], 'Copy'],
    ['Del', 'Trash'],
    ['Esc', 'Clear'],
  ],
  rename: [
    ['Enter', 'Keep'],
    ['Esc', 'Cancel'],
  ],
  trash: [
    ['Enter', 'Restore'],
    [['Shift', 'Del'], 'Delete forever'],
  ],
};

// What can be made here: nothing in the Trash, Recent, a search or Drive's states.
function idleHints(st) {
  const list = st.mode === 'list';
  if (st.path === 'drive' && st.drive !== 'ready') return hints.searchOnly;
  if (st.path === 'trash' || st.path === 'recent' || st.search) return list ? hints.browseList : hints.browse;
  return list ? hints.noneList : hints.none;
}

function wordsOf(st, items) {
  if (st.path === 'drive' && st.drive === 'signedOut') return 'Signed out';
  if (st.path === 'drive' && st.drive === 'offline') return 'Offline';
  if (st.load === 'loading') return `Reading ${nameOfPath(st.path)}`;
  if (st.load === 'error') return 'Could not read this folder';
  if (st.search) return `${items.length} found for “${st.search}”`;
  return summaryOf(items, st.selected);
}

export function StatusLine({ state: st, items }) {
  const n = st.selected.length;
  const set = st.renaming
    ? hints.rename
    : st.path === 'trash' && n
      ? hints.trash
      : n > 1
        ? hints.many
        : n
          ? hints.one
          : idleHints(st);
  return (
    <div
      style={{
        display: 'flex',
        alignItems: 'center',
        gap: 10,
        height: frame.status,
        padding: '0 8px',
        fontSize: 12,
        color: 'var(--isla-inkDim)',
      }}
    >
      {st.load === 'loading' ? <LoadingBar width={64} label="Reading" /> : null}
      <span
        role="status"
        style={{
          flex: 1,
          fontVariantNumeric: 'tabular-nums',
          color: st.load === 'error' ? 'var(--isla-danger)' : undefined,
        }}
      >
        {wordsOf(st, items)}
      </span>
      {st.load === 'ready' ? <KeyHints hints={set} /> : null}
    </div>
  );
}
