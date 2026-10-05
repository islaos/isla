// The Desk's keyboard: shortcuts, typing to search, and moving through the listing.
(function () {
  'use strict';

  const FX = window.IslaFiles;
  const { PRINTABLE, isTyping, localRect } = FX;

  // Ctrl (or Cmd) shortcuts by lowercased key; `shift` ones need Shift too.
  function ctrlKeys(desk) {
    const targets = () => desk.targets();
    return new Map([
      ['s', { shift: true, run: () => desk.toggleShelf() }],
      ['l', { run: () => desk.editPath() }],
      ['p', { run: () => desk.openPrint(targets().filter((x) => PRINTABLE.has(x.kind))) }],
      ['d', { run: () => targets().length && desk.addToShelf(targets()) }],
      ['f', { run: () => desk.openSearch('', true) }],
      ['n', { shift: true, run: () => desk.canWrite() && desk.newFolder() }],
      ['c', { shift: true, run: () => targets().length && desk.copyPath(targets()) }],
      ['a', { run: () => desk.selectAll() }],
    ]);
  }

  // Keys on the listing itself; `grid` ones only in the grid, `shift` ones need Shift.
  function listKeys(desk) {
    const { state, el, listbox, say } = desk;
    const list = () => desk.entries();
    const cursor = () => list()[state.cursor];
    return new Map([
      ['ArrowDown', { run: (e) => desk.moveCursor(desk.columns(), e.shiftKey) }],
      ['ArrowUp', { run: (e) => desk.moveCursor(-desk.columns(), e.shiftKey) }],
      ['ArrowRight', { grid: true, run: (e) => desk.moveCursor(1, e.shiftKey) }],
      ['ArrowLeft', { grid: true, run: (e) => desk.moveCursor(-1, e.shiftKey) }],
      ['Home', { run: (e) => desk.moveCursor(-list().length, e.shiftKey) }],
      ['End', { run: (e) => desk.moveCursor(list().length, e.shiftKey) }],
      ['Enter', { run: () => desk.openEntry(cursor()) }],
      [' ', { run: () => desk.openLook() }],
      ['Backspace', { run: () => desk.goBack() }],
      ['F2', { run: () => cursor() && desk.rename(cursor()) }],
      [
        'Delete',
        {
          run: () => {
            if (state.path === 'trash:') desk.deleteForever(desk.targets());
            else if (desk.canWrite()) desk.trash(desk.targets());
            else say('Recent lists files where they live. Open their folder to move them to the Trash.');
          },
        },
      ],
      ['ContextMenu', { run: () => menuAtCursor() }],
      ['F10', { shift: true, run: () => menuAtCursor() }],
    ]);
    function menuAtCursor() {
      const row = listbox.children[state.cursor];
      const r = row ? localRect(el, row) : { x: 360, y: 160, w: 0, h: 0 };
      desk.openItemMenu({ x: r.x + 120, y: r.y + r.h }, true);
    }
  }

  // Alt with an arrow walks the history and goes up.
  const ALT_KEYS = new Map([
    ['ArrowLeft', 'goBack'],
    ['ArrowRight', 'goForward'],
    ['ArrowUp', 'goUp'],
  ]);

  FX.deskKeys = (desk) => {
    const { state, el, listbox, d } = desk;
    const ctrlMap = ctrlKeys(desk);
    const listMap = listKeys(desk);

    function shortcut(e) {
      const ctrl = e.ctrlKey || e.metaKey;
      const key = ctrl && ctrlMap.get(e.key.toLowerCase());
      if (key && (!key.shift || e.shiftKey)) return key.run(), true;
      const nav = e.altKey && ALT_KEYS.get(e.key);
      if (nav) return desk[nav](), true;
      return false;
    }
    function listKey(e) {
      const key = listMap.get(e.key);
      if (!key || (key.grid && state.view !== 'grid') || (key.shift && !e.shiftKey)) return false;
      key.run(e);
      return true;
    }
    function dismiss() {
      if (state.sel.size > 1) return desk.selectOnly(state.cursor);
      if (d.onDismiss) d.onDismiss();
    }
    const typed = (e) => e.key.length === 1 && e.key !== ' ' && !(e.ctrlKey || e.metaKey) && !e.altKey;

    function handleKey(e) {
      if (shortcut(e)) return true;
      if (state.scanning) {
        if (e.key === 'Escape') return desk.closeScan(true), true;
        return false;
      }
      if (state.search) return false;
      if (e.key === 'Escape') return dismiss(), true;
      // Typing anywhere searches.
      if (typed(e)) return desk.openSearch(e.key, true), true;
      // The rest moves through the listing; on a button, keys stay its own.
      if (e.target !== listbox) return false;
      return listKey(e);
    }

    el.addEventListener('keydown', (e) => {
      if (state.sheet) return;
      if (desk.look.isOpen || desk.searchLook.isOpen) return;
      if (desk.hasMenu()) return;
      if (isTyping(e)) return;
      if (handleKey(e)) {
        e.preventDefault();
        e.stopPropagation();
      }
    });
  };
})();
