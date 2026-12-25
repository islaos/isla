// What every file row and grid cell answers to, in one place: click, Ctrl and Shift click, double click, right click, the start of a drag, and its role and selection for assistive tech.
import { pathOfFolder } from '../data/tree.js';

// `item`, `index`, `state`, `act` ({pick, openItem, itemMenu, dragStart}).
// A roving tab stop: only the anchor (or the first item) takes Tab.
export function itemProps(item, index, st, act = {}) {
  const selected = st.selected.includes(item.id);
  const stop = st.anchor ? st.anchor === item.id : index === 0;
  return {
    role: 'option',
    'aria-selected': selected,
    'aria-label': item.name,
    tabIndex: stop ? 0 : -1,
    'data-item': item.id,
    'data-drop': item.kind === 'folder' ? (pathOfFolder[item.id] ?? item.id) : undefined,
    onPress: (e) => act.pick?.(item.id, { ctrl: e.ctrlKey || e.metaKey, shift: e.shiftKey }),
    onDoubleClick: () => act.openItem?.(item.id, index),
    onContextMenu: (e) => act.itemMenu?.(e, item.id),
    onPointerDown: (e) => act.dragStart?.(e, item.id),
  };
}

// A long name kept to `max` characters by eliding its middle, so the
// extension stays readable (FileGrid.qml elides in the middle).
export function middleElide(name, max = 30) {
  if (name.length <= max) return name;
  const tail = Math.ceil((max - 1) * 0.4);
  return `${name.slice(0, max - 1 - tail)}…${name.slice(-tail)}`;
}
