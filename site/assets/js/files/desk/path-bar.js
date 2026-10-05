// The Desk's path bar as a field: Ctrl+L or a double-click to type a path, Tab completes a folder.
(function () {
  'use strict';

  const FX = window.IslaFiles;
  const { Store, tidy } = FX;

  FX.deskPathBar = (desk) => {
    const { state, say, pathInput } = desk;

    // PathBar.qml: Ctrl+L or a double-click turns it into a field. Tab
    // completes a folder, Enter goes, Esc gives up.
    function editPath() {
      if (state.scanning) desk.closeScan(false);
      state.editingPath = true;
      pathInput.value = desk.isVirtual() ? '~/' : tidy(state.path) + '/';
      desk.renderToolbar();
      pathInput.focus({ preventScroll: true });
      pathInput.select();
      say('Type a path. Tab completes a folder, Enter goes there, Esc gives up.');
    }
    function endPath(focus) {
      state.editingPath = false;
      desk.renderToolbar();
      if (focus) desk.refocus();
    }
    function go() {
      let p = pathInput.value.trim().replace(/\/+$/, '') || '~';
      if (p.startsWith('/home/')) p = '~' + p.replace(/^\/home\/[^/]+/, '');
      const node = Store.get(p);
      if (node && node.dir) {
        endPath(false);
        desk.navigate(p);
        desk.refocus();
      } else {
        pathInput.classList.add('is-wrong');
        setTimeout(() => pathInput.classList.remove('is-wrong'), 400);
        say(`No folder at ${p}. Tab completes the folders that are there.`);
      }
    }
    function complete() {
      const v = pathInput.value;
      const cut = v.lastIndexOf('/');
      const dir = Store.get(v.slice(0, cut) || '~');
      const stem = v.slice(cut + 1).toLowerCase();
      if (!dir || !dir.dir) return;
      const match = dir.kids.filter((k) => k.dir && k.name.toLowerCase().startsWith(stem));
      if (match.length) pathInput.value = v.slice(0, cut + 1) + match[0].name + '/';
    }
    pathInput.addEventListener('keydown', (e) => {
      e.stopPropagation();
      if (e.key === 'Escape') {
        e.preventDefault();
        endPath(true);
      } else if (e.key === 'Enter') {
        e.preventDefault();
        go();
      } else if (e.key === 'Tab') {
        e.preventDefault();
        complete();
      }
    });
    pathInput.addEventListener('blur', () => state.editingPath && endPath(false));

    Object.assign(desk, { editPath });
  };
})();
