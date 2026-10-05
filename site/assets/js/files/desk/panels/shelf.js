// The Desk's shelf: files gathered from anywhere, moved, copied or printed together.
(function () {
  'use strict';

  const FX = window.IslaFiles;
  const { glyph, h } = window.Isla;
  const { PRINTABLE, Store, button, parentLabel, thumb } = FX;

  FX.deskShelf = (desk) => {
    const { state, say, shelfEl } = desk;

    function shelfItem(node) {
      return h('div', 'fd-shelf-item', [
        h('span', 'fd-shelf-thumb', thumb(node)),
        h('span', 'fd-shelf-text', [h('b', null, node.name), h('span', null, 'from ' + parentLabel(node))]),
        button('fd-shelf-x', glyph('close'), 'Remove ' + node.name + ' from the shelf', () => {
          state.shelf = state.shelf.filter((s) => s !== node);
          desk.render();
          say(`${node.name} left the shelf. The file itself stays where it is.`);
        }),
      ]);
    }
    function renderShelf() {
      shelfEl.hidden = !state.shelfOpen;
      if (!state.shelfOpen) return;
      const n = state.shelf.length;
      const places = new Set(state.shelf.map((x) => (x.parent ? x.parent.path : x.from))).size;
      const here = Store.get(state.path);
      const target = here && here.dir ? here : null;
      const items = state.shelf.map(shelfItem);
      const move = button('fd-shelf-move', [glyph('move'), target ? `Move ${n} to ${target.parent ? target.name : 'Home'}` : 'Open a folder to move them'], null, () => shelfTransfer(false));
      move.disabled = !n || !target;
      const copyBtn = button('fd-pillbtn', [glyph('copy'), 'Copy here'], null, () => shelfTransfer(true));
      copyBtn.disabled = !n || !target;
      const printBtn = button('fd-pillbtn', [glyph('printer'), 'Print'], null, () => desk.openPrint(state.shelf.filter((x) => PRINTABLE.has(x.kind))));
      printBtn.disabled = !state.shelf.some((x) => PRINTABLE.has(x.kind));
      const clear = button('fd-shelf-clear', 'Clear shelf', null, () => {
        state.shelf = [];
        desk.render();
        say('Shelf cleared. The files stay where they are.');
      });
      clear.disabled = !n;
      shelfEl.replaceChildren(
        h('div', 'fd-shelf-head', [h('b', null, [glyph('tray_full'), 'Shelf']), button('fd-shelf-x', glyph('close'), 'Put the shelf away', () => desk.toggleShelf(false))]),
        h('p', 'fd-shelf-sub', n ? `${n} ${n === 1 ? 'file' : 'files'} from ${places} ${places === 1 ? 'place' : 'places'}, kept until you clear them` : 'Empty. Ctrl+D adds the selection.'),
        h('div', 'fd-shelf-list', items),
        h('div', 'fd-shelf-actions', [move, h('div', 'fd-shelf-row', [copyBtn, printBtn]), clear])
      );
    }
    async function shelfTransfer(copy) {
      const dir = Store.get(state.path);
      if (!dir || !dir.dir || !state.shelf.length) return;
      const list = state.shelf.slice();
      const from = new Set(list.map((x) => x.parent.path)).size;
      const moved = await desk.transfer(list, dir, copy);
      if (!copy) state.shelf = state.shelf.filter((s) => !moved.includes(s) && s.parent !== dir);
      state.sel = new Set(moved.map((m) => m.path));
      const all = desk.entries();
      state.cursor = Math.max(0, all.findIndex((e) => state.sel.has(e.path)));
      desk.render();
      if (moved.length)
        say(`${copy ? 'Copied' : 'Moved'} ${moved.length} ${moved.length === 1 ? 'file' : 'files'} from ${from > 1 ? from + ' folders' : 'the shelf'} into ${dir.name}, together.`);
    }

    Object.assign(desk, { renderShelf });
  };
})();
