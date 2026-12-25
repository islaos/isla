// Changing things: renaming, new folders, moving to the Trash with Undo, dropping, restoring, the sheets.
import { glyphs } from '../../kit/core/glyphs.js';
import { renameProblem } from '../browser/RenameField.jsx';
import { itemOf, itemsOf } from '../data/files-state.js';
import { nameOfPath, trip } from '../data/tree.js';
import { nameList, toastOf } from './toast.js';

export function editAct(st, send) {
  const now = { ago: 0, at: '10:24' };
  const trash = (ids = st.selected) => {
    if (!ids.length) return null;
    if (st.path === 'trash') return send({ sheet: { kind: 'forever', ids }, menu: null });
    return send({
      removed: [...st.removed, ...ids],
      selected: [],
      menu: null,
      undoOf: { removed: st.removed, selected: st.selected },
      ...toastOf(`Moved ${nameList(st, ids)} to Trash`, glyphs.trash, 'neutral', true),
    });
  };
  return {
    startRename: (id = st.selected[0]) =>
      id && send({ renaming: id, renameText: itemOf(st, id).name, selected: [id], anchor: id, menu: null }),
    renameText: (renameText) => send({ renameText }),
    commit: () => {
      const id = st.renaming;
      const text = st.renameText.trim();
      if (!id || renameProblem(text, itemsOf(st), id)) return send({ renaming: null });
      return send({
        renaming: null,
        renamed: text === itemOf(st, id).name ? st.renamed : { ...st.renamed, [id]: text },
      });
    },
    cancel: () => send({ renaming: null }),
    newFolder: () => {
      if (['trash', 'recent', 'drive', 'scanner'].includes(st.path)) return null;
      const names = new Set(itemsOf(st).map((i) => i.name));
      const name = ['New folder', ...Array.from({ length: 9 }, (_, i) => `New folder ${i + 2}`)].find(
        (n) => !names.has(n),
      );
      const id = `new-${st.added.length + 1}`;
      return send({
        added: [...st.added, { id, name, kind: 'folder', items: 0, parent: st.path, modified: now }],
        selected: [id],
        anchor: id,
        renaming: id,
        renameText: name,
        search: '',
        menu: null,
      });
    },
    trash,
    undo: () => st.undoOf && send({ ...st.undoOf, toast: null, undoOf: null }),
    drop: (ids, path) => {
      if (path === 'trash') return trash(ids);
      if (path === st.path || ['recent', 'scanner'].includes(path)) return null;
      const moved = { ...st.moved, ...Object.fromEntries(ids.map((id) => [id, path])) };
      return send({
        moved,
        selected: [],
        drag: null,
        undoOf: { moved: st.moved, selected: st.selected },
        ...toastOf(`Moved ${nameList(st, ids)} to ${nameOfPath(path)}`, 0xf0252, 'success', true),
      });
    },
  };
}

export function trashAct(st, send) {
  const everything = () => itemsOf({ ...st, load: 'ready' }, 'trash').map((i) => i.id);
  return {
    restore: (ids = st.selected) => {
      const fresh = ids.filter((id) => st.removed.includes(id));
      const old = ids.filter((id) => !fresh.includes(id));
      send({
        removed: st.removed.filter((id) => !fresh.includes(id)),
        purged: [...st.purged, ...old],
        added: [...st.added, ...old.map((id) => ({ ...itemOf(st, id), deleted: undefined, parent: trip }))],
        selected: [],
        menu: null,
        ...toastOf(`Restored ${nameList(st, ids)}`, 0xf099b),
      });
    },
    emptyTrash: () => send({ sheet: { kind: 'empty', count: everything().length }, menu: null }),
    confirmEmpty: () =>
      send({
        purged: [...st.purged, ...everything()],
        selected: [],
        sheet: null,
        ...toastOf('Trash emptied', glyphs.trash, 'neutral'),
      }),
    confirmForever: () =>
      send({
        purged: [...st.purged, ...(st.sheet?.ids ?? [])],
        selected: [],
        sheet: null,
        ...toastOf('Deleted forever', glyphs.trash, 'neutral'),
      }),
    info: (id = st.selected[0]) => id && send({ sheet: { kind: 'info', id }, menu: null }),
    closeSheet: () => send({ sheet: null }),
    copyPath: () => send(toastOf('Path copied', glyphs.copy)),
  };
}
