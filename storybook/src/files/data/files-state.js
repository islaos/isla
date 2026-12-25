// The Files and Viewer stories' state: what the island shows (pill, Files, Viewer), the folder, view mode, selection, rename, drag, menus and sheets, the items each folder lists after edits, and the island's size.
import { textWidth } from '../../calendar/parts/measure.js';
import { viewerSize } from '../viewer/viewer-geometry.js';
import { appBox } from './layout.js';
import { byId, folders, recent, trip } from './tree.js';

// `view` rest (the pill), files or viewer. `mode` grid or list. `load`
// ready, loading, empty or error. `selected` ids, `anchor` the Shift
// range's start, `renaming` the id in its field with `renameText`.
// `removed`, `purged` (deleted forever), `renamed`, `added` and `moved`
// are the edits so far. `open` the id in
// the Viewer, `info` its panel, `playing` {at, from} while a video plays.
export const filesBase = {
  view: 'files',
  path: trip,
  mode: 'grid',
  sort: 'name',
  load: 'ready',
  selected: [],
  anchor: null,
  renaming: null,
  renameText: '',
  search: '',
  hidden: false,
  menu: null,
  sheet: null,
  toast: null,
  drag: null,
  band: null,
  removed: [],
  purged: [],
  renamed: {},
  added: [],
  moved: {},
  back: [],
  forward: [],
  undoOf: null,
  open: null,
  from: null,
  info: false,
  playing: null,
  position: 0,
  muted: false,
  drive: 'ready',
  backup: 'running',
};

const named = (st) => (i) => (st.renamed?.[i.id] ? { ...i, name: st.renamed[i.id] } : i);

function sorted(list, sort) {
  const by =
    {
      name: (a, b) => a.name.localeCompare(b.name, 'en', { numeric: true }),
      modified: (a, b) => (a.modified?.ago ?? 0) - (b.modified?.ago ?? 0),
      size: (a, b) => (b.size ?? 0) - (a.size ?? 0),
    }[sort] ?? (() => 0);
  return [...list].sort((a, b) => (b.kind === 'folder') - (a.kind === 'folder') || by(a, b));
}

// What `path` lists in `st`: the folder's items with the story's edits;
// in the Trash, what was trashed in the story first; Recent by use.
export function itemsOf(st, path = st.path) {
  if (st.load === 'empty' || st.load === 'loading' || st.load === 'error') return [];
  const removed = new Set(st.removed ?? []);
  const moved = st.moved ?? {};
  if (path === 'trash') {
    const fresh = (st.removed ?? [])
      .map((id) => ({ ...byId[id], deleted: { ago: 0, at: '10:24' } }))
      .filter((i) => i.id);
    const purged = new Set(st.purged ?? []);
    return [...fresh, ...folders.trash].filter((i) => !purged.has(i.id)).map(named(st));
  }
  if (path === 'recent')
    return recent
      .filter((id) => !removed.has(id))
      .map((id) => byId[id])
      .map(named(st));
  const here = (folders[path] ?? []).filter((i) => !removed.has(i.id) && !moved[i.id]);
  const arrived = Object.entries(moved)
    .filter(([, to]) => to === path)
    .map(([id]) => byId[id]);
  const added = (st.added ?? []).filter((i) => i.parent === path && !removed.has(i.id));
  return sorted([...here, ...arrived, ...added].map(named(st)), st.sort);
}

// What the browser shows: the folder's items, or while searching every
// item under the folder whose name holds the words.
export function shownOf(st) {
  const q = st.search.trim().toLowerCase();
  if (!q) return itemsOf(st);
  const under = Object.keys(folders).filter((k) => k !== 'trash' && (k === st.path || k.startsWith(`${st.path}/`)));
  return under
    .flatMap((k) => itemsOf(st, k).map((i) => ({ ...i, folder: k })))
    .filter((i) => i.name.toLowerCase().includes(q));
}

// The pictures and videos the Viewer pages through: those beside `id`.
export function mediaOf(st, id) {
  const path = Object.keys(folders).find((k) => folders[k].some((i) => i.id === id)) ?? trip;
  return itemsOf({ ...st, load: 'ready', search: '' }, path).filter((i) => i.kind === 'image' || i.kind === 'video');
}

export const itemOf = (st, id) => (id ? named(st)(byId[id] ?? (st.added ?? []).find((i) => i.id === id) ?? {}) : null);

// The rest pill: the last saved picture's name beside its thumbnail.
export const glanceSpec = { height: 32, radius: 16, thumb: 20, thumbRadius: 6, padX: 6, gap: 8, text: 13 };
export const glanceWidth = (name, family) =>
  Math.round(glanceSpec.padX + glanceSpec.thumb + glanceSpec.gap + textWidth(name, glanceSpec.text, 600, family) + 14);

// The island for `st`: the pill, the Files app or the Viewer fitted to
// what it shows.
export function filesSizer(family) {
  return (st) => {
    if (st.view === 'files') return { activity: 'app', w: appBox.width, h: appBox.height, r: appBox.radius };
    if (st.view === 'viewer') return viewerSize(itemOf(st, st.open), st.info);
    const item = itemOf(st, st.open ?? 'lighthouse');
    return { activity: 'pager', w: glanceWidth(item.name, family), h: glanceSpec.height, r: glanceSpec.radius };
  };
}
