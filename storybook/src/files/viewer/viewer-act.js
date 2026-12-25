// The Viewer's handlers over `send`: paging through the folder, play and pause on the story clock, sound, the info panel, Trash with Undo, Show in Files, and closing back to the browser.
import { clock } from '../../clock/clock.js';
import { glyphs } from '../../kit/core/glyphs.js';
import { itemOf, mediaOf } from '../data/files-state.js';
import { folders } from '../data/tree.js';

const toast = (text, glyph, tone = 'success', undo = false) => ({
  toast: { text, glyph, tone, undo, at: clock.get().time },
});

// Where the video is at `time`: the paused position, or where it got to
// since Play, held at its end.
export function positionOf(st, item, time) {
  if (!st.playing) return st.position ?? 0;
  return Math.min(item?.duration ?? 0, st.playing.from + Math.max(0, time - st.playing.at));
}

// `st`, `send`, `all` (the browser's handlers, for go).
export function viewerAct(st, send, all = {}) {
  const now = () => clock.get().time;
  const item = itemOf(st, st.open);
  const list = st.open ? mediaOf(st, st.open) : [];
  const show = (id) => {
    const next = itemOf(st, id);
    send({
      open: id,
      from: null,
      selected: [id],
      anchor: id,
      position: 0,
      playing: next.kind === 'video' ? { at: now(), from: 0 } : null,
    });
  };
  const page = (d) => {
    const i = list.findIndex((x) => x.id === st.open);
    if (list.length > 1) show(list[(i + d + list.length) % list.length].id);
  };
  return {
    next: () => page(1),
    prev: () => page(-1),
    show,
    toggleInfo: () => send({ info: !st.info }),
    play: () => {
      if (item?.kind !== 'video') return null;
      if (st.playing) return send({ playing: null, position: positionOf(st, item, now()) });
      const from = positionOf(st, item, now()) >= item.duration ? 0 : st.position;
      return send({ playing: { at: now(), from } });
    },
    seek: (position) => send({ position, playing: st.playing ? { at: now(), from: position } : null }),
    mute: () => send({ muted: !st.muted }),
    closeViewer: () => send({ view: 'files', playing: null, info: false }),
    rest: () => send({ view: 'viewer', open: st.open ?? 'lighthouse', from: null }),
    copy: () => send(toast('Copied', glyphs.copy)),
    edit: () => send(toast(`${item.name} opens in the image editor`, glyphs.pencil, 'neutral')),
    showInFiles: () => {
      const path = Object.keys(folders).find((k) => folders[k].some((x) => x.id === st.open)) ?? st.path;
      send({ view: 'files', playing: null, info: false });
      if (path !== st.path) all.go?.(path);
      send({ selected: [st.open], anchor: st.open });
    },
    trashOpen: () => {
      const i = list.findIndex((x) => x.id === st.open);
      const rest = list.filter((x) => x.id !== st.open);
      const next = rest[Math.min(i, rest.length - 1)];
      const undoOf = { removed: st.removed, open: st.open, view: 'viewer', selected: st.selected };
      send({
        removed: [...st.removed, st.open],
        undoOf,
        playing: null,
        ...toast(`Moved ${item.name} to Trash`, glyphs.trash, 'neutral', true),
        ...(next ? { open: next.id, from: null, selected: [next.id] } : { view: 'files', selected: [] }),
      });
    },
  };
}
