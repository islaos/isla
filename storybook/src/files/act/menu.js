// The context menus: where they open, and what each of their items runs.
import { glyphs } from '../../kit/core/glyphs.js';
import { menuSpot } from '../../shell/flows/shell-act.js';
import { nameList, toastOf } from './toast.js';

export function menuAct(st, send, stage, all) {
  const at = (e) =>
    e?.clientX != null
      ? menuSpot(e, stage.current)
      : (() => {
          const box = stage.current.getBoundingClientRect();
          const r = (document.activeElement ?? stage.current).getBoundingClientRect();
          return { x: r.left - box.left, y: r.bottom - box.top + 4, bounds: { width: box.width, height: box.height } };
        })();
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
