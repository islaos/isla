// The Files and Viewer keyboard: arrows, Enter, F2, Delete, Ctrl A, Ctrl Shift N, Ctrl F, the views and history in the browser; paging, play, info and Trash in the Viewer; Escape closing one layer at a time.
import { columnsOf, frame } from './data/layout.js';

const typing = (e) => ['INPUT', 'TEXTAREA'].includes(e.target.tagName);

// Keep focus on the item the keys moved to: the roving tab stop, once
// the frame that moved it has drawn.
const focusStop = (root) => requestAnimationFrame(() => root?.querySelector('[data-item][tabindex="0"]')?.focus());

function browserKeys(st, act, e) {
  const ctrl = e.ctrlKey || e.metaKey;
  const cols = st.mode === 'grid' ? columnsOf(frame.mainW) : 1;
  const arrows = { ArrowLeft: -1, ArrowRight: 1, ArrowUp: -cols, ArrowDown: cols };
  if (st.mode === 'list') Object.assign(arrows, { ArrowLeft: 0, ArrowRight: 0 });
  if (e.altKey) return { ArrowLeft: act.back, ArrowRight: act.forward, ArrowUp: act.up }[e.key];
  if (ctrl) {
    const k = e.key.toLowerCase();
    if (k === 'n' && e.shiftKey) return act.newFolder;
    return {
      a: act.selectAll,
      f: () => e.currentTarget.querySelector('input[type="search"], input')?.focus(),
      1: () => act.mode('grid'),
      2: () => act.mode('list'),
      h: () => act.trigger({ action: 'hidden' }),
    }[k];
  }
  if (arrows[e.key]) return () => act.step(arrows[e.key], e.shiftKey);
  const one = st.selected.length === 1 ? st.selected[0] : null;
  return {
    Enter: one ? () => act.openItem(one) : null,
    ' ': one ? () => act.openItem(one) : null,
    F2: one ? () => act.startRename(one) : null,
    Delete: st.selected.length ? () => act.trash() : null,
    Backspace: act.back,
  }[e.key];
}

function viewerKeys(act, e) {
  if (e.ctrlKey || e.metaKey || e.altKey) return null;
  if (e.key === ' ' && e.target.tagName === 'BUTTON') return null;
  return {
    ArrowLeft: act.prev,
    ArrowRight: act.next,
    ' ': act.play,
    k: act.play,
    m: act.mute,
    i: act.toggleInfo,
    e: act.edit,
    f: act.showInFiles,
    Delete: act.trashOpen,
  }[e.key];
}

// Escape closes the Viewer, then clears the search, then the selection.
function escape(st, act) {
  if (st.view === 'viewer') act.closeViewer();
  else if (st.search) act.search('');
  else if (st.selected.length) act.clear();
}

// A plain printable key in the browser starts (or extends) a search.
const typeAhead = (e) => e.key.length === 1 && /\S/.test(e.key) && !e.ctrlKey && !e.metaKey && !e.altKey;

function browserKey(st, act, e) {
  if (typeAhead(e)) {
    e.preventDefault();
    act.search(st.search + e.key);
    e.currentTarget.querySelector('input[type="search"], input')?.focus();
    return;
  }
  const run = browserKeys(st, act, e);
  if (!run) return;
  e.preventDefault();
  run();
  if (e.key.startsWith('Arrow') && !e.altKey) focusStop(e.currentTarget);
}

// `st` the state now, `act` from filesAct. Escape is left to the field,
// the scrim and the menu while they are open, so one press closes one
// layer; typing a letter in the browser starts a search.
export function filesKeys(st, act) {
  return (e) => {
    if (st.menu || st.sheet || st.renaming || typing(e)) return;
    if (e.key === 'Escape') return escape(st, act);
    if (st.view === 'files') return browserKey(st, act, e);
    const run = st.view === 'viewer' && viewerKeys(act, e);
    if (run) (e.preventDefault(), run());
  };
}
