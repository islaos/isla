// The Desk's selection: clicks with Shift and Ctrl, the keyboard cursor, select all and clearing.
(function () {
  'use strict';

  const FX = window.IslaFiles;
  const { localPoint } = FX;

  FX.deskSelection = (desk) => {
    const { state, el, listbox, browse, empty } = desk;

    function selectOnly(i) {
      const e = desk.entries()[i];
      state.sel = new Set(e ? [e.path] : []);
      state.cursor = state.anchor = i;
      desk.paintSelection();
    }
    function click(i, e) {
      const list = desk.entries();
      const entry = list[i];
      if (e.shiftKey) {
        const [a, b] = [Math.min(state.anchor, i), Math.max(state.anchor, i)];
        state.sel = new Set(list.slice(a, b + 1).map((x) => x.path));
        state.cursor = i;
      } else if (e.ctrlKey || e.metaKey) {
        if (state.sel.has(entry.path)) state.sel.delete(entry.path);
        else state.sel.add(entry.path);
        state.cursor = state.anchor = i;
      } else {
        state.sel = new Set([entry.path]);
        state.cursor = state.anchor = i;
      }
      desk.paintSelection();
    }
    function columns() {
      if (state.view !== 'grid') return 1;
      const rows = listbox.children;
      if (!rows.length) return 1;
      const top = rows[0].offsetTop;
      let n = 0;
      while (n < rows.length && rows[n].offsetTop === top) n++;
      return Math.max(1, n);
    }
    function moveCursor(delta, extend) {
      const list = desk.entries();
      if (!list.length) return;
      const i = Math.max(0, Math.min(list.length - 1, state.cursor + delta));
      if (extend) {
        const [a, b] = [Math.min(state.anchor, i), Math.max(state.anchor, i)];
        state.sel = new Set(list.slice(a, b + 1).map((x) => x.path));
        state.cursor = i;
        desk.paintSelection();
      } else selectOnly(i);
    }
    function selectAll() {
      state.sel = new Set(desk.entries().map((e) => e.path));
      desk.paintSelection();
    }

    browse.addEventListener('pointerdown', (e) => {
      if (e.target === browse || e.target === listbox || e.target === empty) {
        state.sel = new Set();
        desk.paintSelection();
        listbox.focus({ preventScroll: true });
      }
    });
    browse.addEventListener('contextmenu', (e) => {
      if (e.target.closest('.fd-row, .fd-tile')) return;
      e.preventDefault();
      state.sel = new Set();
      desk.paintSelection();
      desk.openFolderMenu(localPoint(el, e), false);
    });

    Object.assign(desk, { selectOnly, click, columns, moveCursor, selectAll });
  };
})();
