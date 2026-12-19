// The Files Interactive story's handlers over `send`: going places, selecting, opening, renaming, new folders, moving to the Trash with Undo, dropping, the menus and the sheets.
import { clock } from '../clock/clock.js';
import { glyphs } from '../kit/core/glyphs.js';
import { menuSpot } from '../shell/flows/shell-act.js';
import { renameProblem } from './browser/RenameField.jsx';
import { itemOf, itemsOf, shownOf } from './data/files-state.js';
import { countOf } from './data/format.js';
import { frame, appBox, listSpec, rowOf, thumbFromCentre } from './data/layout.js';
import { nameOfPath, pathOfFolder, trip } from './data/tree.js';
import { viewerAct } from './viewer/viewer-act.js';

export const toastOf = (text, glyph = glyphs.check, tone = 'success', undo = false) => ({ toast: { text, glyph, tone, undo, at: clock.get().time } });

const nameList = (st, ids) => (ids.length === 1 ? itemOf(st, ids[0]).name : countOf(ids.length));

// Where a picture zooms from: its grid thumbnail, or its list icon.
export function fromOf(st, index) {
  if (st.mode === 'grid') return thumbFromCentre(index);
  const r = rowOf(index);
  return { dx: frame.mainX + listSpec.iconX - appBox.width / 2, y: frame.bodyY + r.y + 10, w: listSpec.icon, h: listSpec.icon };
}

function placeAct(st, send) {
  const leave = { selected: [], anchor: null, menu: null, renaming: null, load: 'ready' };
  return {
    go: (path, search = '') => (path === st.path ? send({ search, ...leave }) : send({ path, search, back: [...st.back, st.path], forward: [], ...leave })),
    back: () => st.back.length && send({ path: st.back.at(-1), back: st.back.slice(0, -1), forward: [st.path, ...st.forward], search: '', ...leave }),
    forward: () => st.forward.length && send({ path: st.forward[0], forward: st.forward.slice(1), back: [...st.back, st.path], search: '', ...leave }),
    up: () => st.path.includes('/') && send({ path: st.path.slice(0, st.path.lastIndexOf('/')), back: [...st.back, st.path], forward: [], search: '', ...leave }),
    search: (search) => send({ search, selected: [], anchor: null }),
    mode: (mode) => send({ mode }),
    retry: () => send({ load: 'ready' }),
    reconnect: () => send({ drive: 'ready', backup: 'running', ...toastOf(`${nameOfPath('drive')} is connected`, 0xf0160) }),
  };
}

function pickAct(st, send) {
  const ids = () => shownOf(st).map((i) => i.id);
  const pick = (id, { ctrl = false, shift = false } = {}) => {
    if (ctrl) return send({ selected: st.selected.includes(id) ? st.selected.filter((x) => x !== id) : [...st.selected, id], anchor: id, menu: null });
    if (shift && st.anchor) {
      const list = ids();
      const [a, b] = [list.indexOf(st.anchor), list.indexOf(id)].sort((x, y) => x - y);
      return send({ selected: list.slice(a, b + 1), menu: null });
    }
    return send({ selected: [id], anchor: id, menu: null });
  };
  return {
    pick,
    clear: () => (st.selected.length || st.menu) && send({ selected: [], anchor: null, menu: null }),
    selectAll: () => send({ selected: ids(), menu: null }),
    // Arrows: `delta` items on (a grid row is `columns`), Shift extends.
    step: (delta, shift) => {
      const list = ids();
      if (!list.length) return null;
      const at = list.indexOf(st.anchor);
      const id = list[Math.max(0, Math.min(list.length - 1, at < 0 ? 0 : at + delta))];
      if (!shift) return send({ selected: [id], anchor: id });
      const from = list.indexOf(st.selected[0] ?? id);
      const [a, b] = [from, list.indexOf(id)].sort((x, y) => x - y);
      return send({ selected: list.slice(a, b + 1), anchor: id });
    },
  };
}

function editAct(st, send) {
  const now = { ago: 0, at: '10:24' };
  const trash = (ids = st.selected) => {
    if (!ids.length) return null;
    if (st.path === 'trash') return send({ sheet: { kind: 'forever', ids }, menu: null });
    return send({ removed: [...st.removed, ...ids], selected: [], menu: null, undoOf: { removed: st.removed, selected: st.selected }, ...toastOf(`Moved ${nameList(st, ids)} to Trash`, glyphs.trash, 'neutral', true) });
  };
  return {
    startRename: (id = st.selected[0]) => id && send({ renaming: id, renameText: itemOf(st, id).name, selected: [id], anchor: id, menu: null }),
    renameText: (renameText) => send({ renameText }),
    commit: () => {
      const id = st.renaming;
      const text = st.renameText.trim();
      if (!id || renameProblem(text, itemsOf(st), id)) return send({ renaming: null });
      return send({ renaming: null, renamed: text === itemOf(st, id).name ? st.renamed : { ...st.renamed, [id]: text } });
    },
    cancel: () => send({ renaming: null }),
    newFolder: () => {
      if (['trash', 'recent', 'drive', 'scanner'].includes(st.path)) return null;
      const names = new Set(itemsOf(st).map((i) => i.name));
      const name = ['New folder', ...Array.from({ length: 9 }, (_, i) => `New folder ${i + 2}`)].find((n) => !names.has(n));
      const id = `new-${st.added.length + 1}`;
      return send({ added: [...st.added, { id, name, kind: 'folder', items: 0, parent: st.path, modified: now }], selected: [id], anchor: id, renaming: id, renameText: name, search: '', menu: null });
    },
    trash,
    undo: () => st.undoOf && send({ ...st.undoOf, toast: null, undoOf: null }),
    drop: (ids, path) => {
      if (path === 'trash') return trash(ids);
      if (path === st.path || ['recent', 'scanner'].includes(path)) return null;
      const moved = { ...st.moved, ...Object.fromEntries(ids.map((id) => [id, path])) };
      return send({ moved, selected: [], drag: null, undoOf: { moved: st.moved, selected: st.selected }, ...toastOf(`Moved ${nameList(st, ids)} to ${nameOfPath(path)}`, 0xf0252, 'success', true) });
    },
  };
}

function trashAct(st, send) {
  const everything = () => itemsOf({ ...st, load: 'ready' }, 'trash').map((i) => i.id);
  return {
    restore: (ids = st.selected) => {
      const fresh = ids.filter((id) => st.removed.includes(id));
      const old = ids.filter((id) => !fresh.includes(id));
      send({ removed: st.removed.filter((id) => !fresh.includes(id)), purged: [...st.purged, ...old], added: [...st.added, ...old.map((id) => ({ ...itemOf(st, id), deleted: undefined, parent: trip }))], selected: [], menu: null, ...toastOf(`Restored ${nameList(st, ids)}`, 0xf099b) });
    },
    emptyTrash: () => send({ sheet: { kind: 'empty', count: everything().length }, menu: null }),
    confirmEmpty: () => send({ purged: [...st.purged, ...everything()], selected: [], sheet: null, ...toastOf('Trash emptied', glyphs.trash, 'neutral') }),
    confirmForever: () => send({ purged: [...st.purged, ...(st.sheet?.ids ?? [])], selected: [], sheet: null, ...toastOf('Deleted forever', glyphs.trash, 'neutral') }),
    info: (id = st.selected[0]) => id && send({ sheet: { kind: 'info', id }, menu: null }),
    closeSheet: () => send({ sheet: null }),
    copyPath: () => send(toastOf('Path copied', glyphs.copy)),
  };
}

function menuAct(st, send, stage, all) {
  const at = (e) => (e?.clientX != null ? menuSpot(e, stage.current) : (() => {
    const box = stage.current.getBoundingClientRect();
    const r = (document.activeElement ?? stage.current).getBoundingClientRect();
    return { x: r.left - box.left, y: r.bottom - box.top + 4, bounds: { width: box.width, height: box.height } };
  })());
  const run = {
    open: (ids) => all.openItem(ids[0]),
    look: (ids) => all.openItem(ids[0]),
    rename: (ids) => all.startRename(ids[0]),
    info: (ids) => all.info(ids[0]),
    copyPath: () => all.copyPath(),
    trash: (ids) => all.trash(ids),
    restore: (ids) => all.restore(ids),
    forever: (ids) => send({ sheet: { kind: 'forever', ids } }),
    newFolder: () => all.newFolder(),
    selectAll: () => all.selectAll(),
    hidden: () => send({ hidden: !st.hidden }),
    copy: (ids) => send(toastOf(`Copied ${nameList(st, ids)}`, glyphs.copy)),
    cut: (ids) => send(toastOf(`Cut ${nameList(st, ids)}, paste it in another folder`, 0xf0190, 'neutral')),
  };
  return {
    itemMenu: (e, id) => {
      e?.preventDefault?.();
      e?.stopPropagation?.();
      const ids = st.selected.includes(id) ? st.selected : [id];
      send({ menu: { kind: 'item', ids, ...at(e) }, selected: ids, anchor: id });
    },
    backgroundMenu: (e) => (e.preventDefault(), send({ menu: { kind: 'background', ...at(e) }, selected: [] })),
    viewMenu: () => send({ menu: { kind: 'view', ...at(null) } }),
    closeMenu: () => send({ menu: null }),
    trigger: (item) => {
      const a = item.action ?? '';
      const ids = st.menu?.ids ?? [];
      send({ menu: null });
      if (a.startsWith('sort-')) return send({ sort: a.slice(5), menu: null });
      return run[a]?.(ids) ?? null;
    },
  };
}

// `st` the state now, `send` from useHistory, `stage` the menu's ref.
export function filesAct(st, send, stage) {
  const all = { ...placeAct(st, send), ...pickAct(st, send), ...editAct(st, send), ...trashAct(st, send) };
  all.openItem = (id, index = shownOf(st).findIndex((i) => i.id === id)) => {
    const item = itemOf(st, id);
    if (item.kind === 'folder') return all.go(pathOfFolder[id] ?? (item.parent ? `${item.parent}/${item.name}` : id));
    if (item.kind === 'image' || item.kind === 'video') return send({ view: 'viewer', open: id, from: fromOf(st, index), selected: [id], anchor: id, info: false, menu: null, position: 0, playing: item.kind === 'video' ? { at: clock.get().time, from: 0 } : null });
    return send({ menu: null, ...toastOf(`${item.name} opens in its own app`, glyphs.openInNew, 'neutral') });
  };
  return { ...all, ...menuAct(st, send, stage, all), ...viewerAct(st, send, all) };
}
