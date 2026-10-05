// The Desk's listing and paths: what the current folder holds, navigation, history and opening.
(function () {
  'use strict';

  const FX = window.IslaFiles;
  const { K, Store, fmtSize, nameOfPath, quickLook, tidy } = FX;

  FX.deskListing = (desk) => {
    const { state, el, listbox, say } = desk;

    function entries() {
      const list = Store.list(state.path);
      if (state.path === 'recent:' || state.path === 'trash:') return list;
      return list.sort((a, b) => (b.dir ? 1 : 0) - (a.dir ? 1 : 0) || a.name.localeCompare(b.name, 'en', { numeric: true }));
    }
    const isVirtual = () => state.path.endsWith(':');
    const canWrite = () => !isVirtual();

    function navigate(path, opts) {
      if (path === 'scan:') return desk.openScan();
      if (!Store.get(path) && !path.endsWith(':')) return say(`No folder at ${tidy(path)}.`);
      desk.closeSearch(false);
      desk.closeScan(false);
      if (path !== state.path && !(opts && opts.history === false)) {
        state.back.push(state.path);
        state.fwd = [];
      }
      state.path = path;
      state.sel = new Set();
      state.cursor = 0;
      state.anchor = 0;
      if (opts && opts.select) {
        const list = entries();
        opts.select.forEach((p) => state.sel.add(p));
        const i = list.findIndex((e) => opts.select.includes(e.path));
        state.cursor = state.anchor = Math.max(0, i);
      }
      desk.render();
      if (!(opts && opts.quiet)) say(`${nameOfPath(path)}: ${countText()}.`);
    }
    function goBack() {
      if (!state.back.length) return;
      state.fwd.push(state.path);
      const prev = state.path;
      const to = state.back.pop();
      navigate(to, { history: false, select: [prev] });
    }
    function goForward() {
      if (!state.fwd.length) return;
      state.back.push(state.path);
      navigate(state.fwd.pop(), { history: false });
    }
    function goUp() {
      const node = Store.get(state.path);
      if (node && node.parent) navigate(node.parent.path, { select: [node.path] });
    }

    function countText() {
      const list = entries();
      const n = list.length;
      if (!state.sel.size) return n + (n === 1 ? ' item' : ' items');
      let bytes = 0;
      let dirs = 0;
      list.forEach((e) => state.sel.has(e.path) && (e.dir ? dirs++ : (bytes += e.size)));
      return state.sel.size + ' selected' + (state.sel.size > dirs ? ', ' + fmtSize(bytes) : '');
    }
    function selected() {
      return entries().filter((e) => state.sel.has(e.path));
    }
    // The menu, print and shelf act on the selection, else the cursor.
    function targets() {
      const sel = selected();
      if (sel.length) return sel;
      const cur = entries()[state.cursor];
      return cur ? [cur] : [];
    }

    /* ----------------------------------------------------------- opening */

    function openEntry(entry) {
      if (!entry) return;
      if (entry.dir) return navigate(entry.path);
      if (entry.path.startsWith('trash:')) return say(`${entry.name} is in the Trash. Restore it to open it.`);
      say(`${entry.name} opens in ${K(entry).app}, in its own scope, so restarting the island never closes it.`);
    }
    function openLook(i) {
      const list = entries();
      if (!list.length) return;
      const at = i === undefined ? state.cursor : i;
      if (!state.sel.has(list[at].path)) desk.selectOnly(at);
      look.open(list, at);
      say(`Quick Look: ${list[at].name}. The arrow keys go to the next file.`);
    }
    function refocus() {
      if (state.search) state.search.input.focus({ preventScroll: true });
      else if (!state.scanning) listbox.focus({ preventScroll: true });
    }

    const look = quickLook(el, {
      arrows: 'vertical',
      onMove: (entry) => {
        const i = entries().indexOf(entry);
        if (i >= 0) {
          state.cursor = i;
          desk.selectOnly(i);
        }
      },
      onClose: (focus) => focus && refocus(),
      onOpen: (entry) => {
        look.close(false);
        openEntry(entry);
      },
    });

    Object.assign(desk, { entries, isVirtual, canWrite, navigate, goBack, goForward, goUp, countText, selected, targets, openEntry, openLook, refocus, look });
  };
})();
