// The Desk's sheets: one modal at a time over the window, keeping the keyboard inside it.
(function () {
  'use strict';

  const FX = window.IslaFiles;

  FX.deskSheet = (desk) => {
    const { state, sheetLayer } = desk;
    let onSheetEsc = null;
    // Called when a sheet goes away unanswered (another sheet, a demo
    // button), so a job waiting on it is never left hanging.
    let onSheetDrop = null;

    // Keep the keyboard inside the sheet. False when nothing in it takes focus.
    function trapTab(e, node) {
      const all = Array.from(node.querySelectorAll('button:not([disabled]), input, select')).filter((x) => x.offsetParent);
      if (!all.length) return false;
      const i = all.indexOf(document.activeElement);
      if (e.shiftKey && i <= 0) {
        e.preventDefault();
        all[all.length - 1].focus();
      } else if (!e.shiftKey && i === all.length - 1) {
        e.preventDefault();
        all[0].focus();
      }
      return true;
    }
    function sheet(name, node, onEsc, onDrop) {
      if (state.sheet) closeSheet(false);
      state.sheet = name;
      onSheetEsc = onEsc || (() => closeSheet(true));
      onSheetDrop = onDrop || null;
      sheetLayer.replaceChildren(node);
      sheetLayer.classList.add('is-on');
      node.setAttribute('role', 'dialog');
      node.setAttribute('aria-modal', 'true');
      node.tabIndex = -1;
      const first = node.querySelector('select') || node.querySelector('input') || node.querySelector('.fd-sheet-actions button:not([disabled])');
      (first || node).focus({ preventScroll: true });
      node.addEventListener('keydown', (e) => {
        if (e.key === 'Escape') {
          e.preventDefault();
          e.stopPropagation();
          onSheetEsc();
        } else if (e.key === 'Tab' && !trapTab(e, node)) return;
        e.stopPropagation();
      });
    }
    function closeSheet(focus) {
      if (!state.sheet) return;
      state.sheet = null;
      sheetLayer.replaceChildren();
      sheetLayer.classList.remove('is-on');
      const drop = onSheetDrop;
      onSheetDrop = null;
      if (drop) drop();
      if (focus) desk.refocus();
    }
    // A sheet answered: it goes without calling its drop handler.
    function answerSheet() {
      onSheetDrop = null;
      closeSheet(true);
    }

    Object.assign(desk, { sheet, closeSheet, answerSheet });
  };
})();
