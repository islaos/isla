// The Files Interactive story's handlers over `send`: going places, selecting, opening, renaming, new folders, moving to the Trash with Undo, dropping, the menus and the sheets.
import { clock } from '../clock/clock.js';
import { glyphs } from '../kit/core/glyphs.js';
import { itemOf, shownOf } from './data/files-state.js';
import { frame, appBox, listSpec, rowOf, thumbFromCentre } from './data/layout.js';
import { pathOfFolder } from './data/tree.js';
import { editAct, trashAct } from './act/edit.js';
import { menuAct } from './act/menu.js';
import { pickAct, placeAct } from './act/nav.js';
import { toastOf } from './act/toast.js';
import { viewerAct } from './viewer/viewer-act.js';

export { toastOf };

// Where a picture zooms from: its grid thumbnail, or its list icon.
export function fromOf(st, index) {
  if (st.mode === 'grid') return thumbFromCentre(index);
  const r = rowOf(index);
  return {
    dx: frame.mainX + listSpec.iconX - appBox.width / 2,
    y: frame.bodyY + r.y + 10,
    w: listSpec.icon,
    h: listSpec.icon,
  };
}

// `st` the state now, `send` from useHistory, `stage` the menu's ref.
export function filesAct(st, send, stage) {
  const all = { ...placeAct(st, send), ...pickAct(st, send), ...editAct(st, send), ...trashAct(st, send) };
  all.openItem = (id, index = shownOf(st).findIndex((i) => i.id === id)) => {
    const item = itemOf(st, id);
    if (item.kind === 'folder') return all.go(pathOfFolder[id] ?? (item.parent ? `${item.parent}/${item.name}` : id));
    if (item.kind === 'image' || item.kind === 'video')
      return send({
        view: 'viewer',
        open: id,
        from: fromOf(st, index),
        selected: [id],
        anchor: id,
        info: false,
        menu: null,
        position: 0,
        playing: item.kind === 'video' ? { at: clock.get().time, from: 0 } : null,
      });
    return send({ menu: null, ...toastOf(`${item.name} opens in its own app`, glyphs.openInNew, 'neutral') });
  };
  return { ...all, ...menuAct(st, send, stage, all), ...viewerAct(st, send, all) };
}
