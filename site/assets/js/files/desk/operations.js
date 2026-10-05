// The Desk's file operations: shelf adds, Trash and restore, copy path, rename and new folder.
(function () {
  'use strict';

  const FX = window.IslaFiles;
  const { h } = window.Isla;
  const { D, Store, button, kindOf, tidy } = FX;

  FX.deskOperations = (desk) => {
    const { state, say, listbox } = desk;

    function addToShelf(list) {
      let added = 0;
      list.forEach((n) => {
        if (!state.shelf.includes(n)) {
          state.shelf.push(n);
          added++;
        }
      });
      state.shelfOpen = true;
      desk.render();
      say(added ? `Added ${added === 1 ? list[0].name : added + ' files'} to the shelf. It keeps them while you go elsewhere.` : 'Already on the shelf.');
    }
    function toggleShelf(on) {
      state.shelfOpen = on === undefined ? !state.shelfOpen : on;
      desk.render();
      say(state.shelfOpen ? 'The shelf: files collected from anywhere, kept until you clear them.' : 'Shelf put away. It keeps its files.');
    }
    function trash(list) {
      if (!list.length || !desk.canWrite()) return;
      list.forEach((n) => {
        const from = n.parent.path;
        Store.detach(n);
        Store.trash.unshift({ node: n, from });
        state.shelf = state.shelf.filter((s) => s !== n);
      });
      const what = list.length === 1 ? list[0].name : list.length + ' files';
      state.sel = new Set();
      Store.changed();
      desk.runJob({ label: `Moved ${what} to the Trash`, done: true });
      say(`Moved ${what} to the Trash. Restore puts ${list.length === 1 ? 'it' : 'them'} back where ${list.length === 1 ? 'it was' : 'they were'}.`);
    }
    function restore(list) {
      list.forEach((n) => {
        const t = Store.trash.find((x) => x.node === n);
        const dir = Store.get(t.from) || Store.get('~');
        Store.detach(n);
        if (Store.has(dir, n.name)) n.name = Store.freeName(dir, n.name);
        delete n.from;
        Store.put(dir, n);
      });
      Store.changed();
      say(`Restored ${list.length === 1 ? list[0].name : list.length + ' files'} to where ${list.length === 1 ? 'it was' : 'they were'}.`);
    }
    function deleteForever(list) {
      list.forEach((n) => Store.detach(n));
      Store.changed();
      say(`Deleted ${list.length === 1 ? list[0].name : list.length + ' files'} forever.`);
    }
    function confirmEmptyTrash() {
      const n = Store.trash.length;
      if (!n) return;
      desk.sheet(
        'confirm',
        h('div', 'fd-sheet fd-confirm', [
          h('h3', null, 'Empty the Trash?'),
          h('p', null, `${n} ${n === 1 ? 'item' : 'items'} will be deleted forever.`),
          h('div', 'fd-sheet-actions', [
            button('fd-pillbtn', 'Cancel', null, () => desk.closeSheet(true)),
            button('fd-pillbtn is-danger-fill', 'Empty Trash', null, () => {
              Store.trash = [];
              Store.changed();
              desk.closeSheet(true);
              say('The Trash is empty.');
            }),
          ]),
        ])
      );
    }
    function copyPath(list) {
      const paths = list.map((n) => (n.path.startsWith('trash:') ? n.from + '/' + n.name : tidy(n.path)));
      say(`Copied ${paths.length === 1 ? paths[0] : paths.length + ' paths'} to the clipboard.`);
    }

    // Inline rename (RenameField.qml): the stem is selected, Enter keeps.
    function rename(entry) {
      const list = desk.entries();
      const i = list.indexOf(entry);
      const row = listbox.children[i];
      if (!row || !desk.canWrite()) return;
      const field = h('input', 'fd-rename');
      field.value = entry.name;
      field.setAttribute('aria-label', 'New name for ' + entry.name);
      const target = row.querySelector('.fd-name-text, .fd-tile-name');
      target.replaceWith(field);
      const dot = entry.dir ? -1 : entry.name.lastIndexOf('.');
      field.focus({ preventScroll: true });
      field.setSelectionRange(0, dot > 0 ? dot : entry.name.length);
      let done = false;
      const finish = (keep) => {
        if (done) return;
        done = true;
        const name = field.value.trim();
        if (keep && name && name !== entry.name) {
          if (name.includes('/')) say('A name cannot contain a slash.');
          else if (Store.has(entry.parent, name)) say(`There is already a ${name} here.`);
          else {
            const old = entry.name;
            entry.name = name;
            if (!entry.dir) entry.kind = kindOf(name);
            Store.changed();
            state.sel = new Set([entry.path]);
            state.cursor = desk.entries().indexOf(entry);
            say(`Renamed ${old} to ${name}.`);
          }
        }
        desk.render();
        desk.refocus();
      };
      field.addEventListener('keydown', (e) => {
        e.stopPropagation();
        if (e.key === 'Enter') {
          e.preventDefault();
          finish(true);
        } else if (e.key === 'Escape') {
          e.preventDefault();
          finish(false);
        }
      });
      field.addEventListener('blur', () => finish(true));
      field.addEventListener('pointerdown', (e) => e.stopPropagation());
    }
    function newFolder() {
      const dir = Store.get(state.path);
      if (!dir || !dir.dir) return;
      const node = D(Store.has(dir, 'New folder') ? Store.freeName(dir, 'New folder') : 'New folder', [], { when: 'Now', t: FX.tick() });
      Store.put(dir, node);
      Store.changed();
      state.sel = new Set([node.path]);
      state.cursor = desk.entries().indexOf(node);
      desk.render();
      rename(node);
    }

    Object.assign(desk, { addToShelf, toggleShelf, trash, restore, deleteForever, confirmEmptyTrash, copyPath, rename, newFolder });
  };
})();
