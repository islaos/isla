// Going places and choosing: back, forward, up, search, view mode, and the selection.
import { shownOf } from '../data/files-state.js';
import { nameOfPath } from '../data/tree.js';
import { toastOf } from './toast.js';

export function placeAct(st, send) {
  const leave = { selected: [], anchor: null, menu: null, renaming: null, load: 'ready' };
  return {
    go: (path, search = '') =>
      path === st.path
        ? send({ search, ...leave })
        : send({ path, search, back: [...st.back, st.path], forward: [], ...leave }),
    back: () =>
      st.back.length &&
      send({
        path: st.back.at(-1),
        back: st.back.slice(0, -1),
        forward: [st.path, ...st.forward],
        search: '',
        ...leave,
      }),
    forward: () =>
      st.forward.length &&
      send({ path: st.forward[0], forward: st.forward.slice(1), back: [...st.back, st.path], search: '', ...leave }),
    up: () =>
      st.path.includes('/') &&
      send({
        path: st.path.slice(0, st.path.lastIndexOf('/')),
        back: [...st.back, st.path],
        forward: [],
        search: '',
        ...leave,
      }),
    search: (search) => send({ search, selected: [], anchor: null }),
    mode: (mode) => send({ mode }),
    retry: () => send({ load: 'ready' }),
    reconnect: () =>
      send({ drive: 'ready', backup: 'running', ...toastOf(`${nameOfPath('drive')} is connected`, 0xf0160) }),
  };
}

export function pickAct(st, send) {
  const ids = () => shownOf(st).map((i) => i.id);
  const pick = (id, { ctrl = false, shift = false } = {}) => {
    if (ctrl)
      return send({
        selected: st.selected.includes(id) ? st.selected.filter((x) => x !== id) : [...st.selected, id],
        anchor: id,
        menu: null,
      });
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
