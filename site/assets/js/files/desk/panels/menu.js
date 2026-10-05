// The Desk's context menus: the menu panel with one level of submenu, and the item and folder menus.
(function () {
  'use strict';

  const FX = window.IslaFiles;
  const { glyph, h } = window.Isla;
  const { K, PRINTABLE, tidy } = FX;

  // Other apps offered under Open with, per kind.
  const OTHER_APPS = { pdf: ['Text Editor', 'Web Browser'], image: ['GIMP', 'Web Browser'], video: ['Web Browser'], text: ['Web Browser'], sheet: ['Text Editor'] };

  FX.deskMenu = (desk) => {
    const { state, el, say, menuLayer } = desk;
    let menu = null;

    function closeMenu(focus) {
      if (!menu) return;
      menu = null;
      menuLayer.replaceChildren();
      menuLayer.classList.remove('is-on');
      if (focus !== false) desk.refocus();
    }
    function menuRow(item, box) {
      const b = h('button', 'fd-menu-row' + (item.danger ? ' is-danger' : '') + (item.badge ? ' has-badge' : ''), [
        glyph(item.g || 'chevron_right', 'fd-menu-g'),
        h('span', 'fd-menu-label', item.label),
        item.sub ? glyph('chevron_right', 'fd-menu-key') : item.badge ? h('span', 'fd-menu-badge', item.badge) : item.key ? h('span', 'fd-menu-key', item.key) : null,
      ]);
      b.type = 'button';
      b.setAttribute('role', 'menuitem');
      if (item.sub) b.setAttribute('aria-haspopup', 'menu');
      b.addEventListener('click', (e) => {
        e.stopPropagation();
        if (item.sub) return openSub(b, item);
        closeMenu(true);
        item.run();
      });
      b.addEventListener('pointerenter', () => {
        b.focus({ preventScroll: true });
        if (item.sub) openSub(b, item);
        else if (menu && menu.sub && box === menu.main) closeSub();
      });
      return b;
    }
    function menuKey(e, rows, items, onLeave) {
      const i = rows.indexOf(document.activeElement);
      if (e.key === 'ArrowDown' || e.key === 'ArrowUp') {
        e.preventDefault();
        rows[(i + (e.key === 'ArrowDown' ? 1 : -1) + rows.length) % rows.length].focus({ preventScroll: true });
      } else if (e.key === 'ArrowRight' && i >= 0 && items.filter((x) => !x.sep && !x.title)[i].sub) {
        e.preventDefault();
        rows[i].click();
        if (menu.sub) menu.sub.querySelector('.fd-menu-row').focus({ preventScroll: true });
      } else if (e.key === 'ArrowLeft' && onLeave) {
        e.preventDefault();
        onLeave();
      } else if (e.key === 'Escape') {
        e.preventDefault();
        e.stopPropagation();
        if (onLeave) onLeave();
        else closeMenu(true);
      }
    }
    // MenuPanel.qml: rows with a glyph, the label and the shortcut; one
    // level of submenu, opened by hover, Right or Enter.
    function panel(items, onLeave) {
      const box = h('div', 'fd-menu');
      box.setAttribute('role', 'menu');
      const rows = [];
      items.forEach((item) => {
        if (item.sep) return box.append(h('span', 'fd-menu-sep'));
        if (item.title) return box.append(h('span', 'fd-menu-title', item.title));
        const b = menuRow(item, box);
        rows.push(b);
        box.append(b);
      });
      box.addEventListener('keydown', (e) => menuKey(e, rows, items, onLeave));
      return box;
    }
    function place(box, x, y) {
      menuLayer.append(box);
      const W = el.offsetWidth, H = el.offsetHeight;
      const bw = box.offsetWidth, bh = box.offsetHeight;
      box.style.left = Math.max(8, Math.min(x, W - bw - 8)) + 'px';
      box.style.top = Math.max(8, Math.min(y, H - bh - 8)) + 'px';
    }
    function closeSub() {
      if (menu && menu.sub) {
        menu.sub.remove();
        menu.sub = null;
      }
    }
    function openSub(row, item) {
      if (menu.sub && menu.subOf === item) return;
      closeSub();
      const sub = panel(item.sub, () => {
        closeSub();
        row.focus({ preventScroll: true });
      });
      menu.sub = sub;
      menu.subOf = item;
      const r = row.offsetTop + menu.main.offsetTop - 6;
      place(sub, menu.main.offsetLeft + menu.main.offsetWidth - 4, r);
      // No room on the right: open to the left.
      if (sub.offsetLeft < menu.main.offsetLeft + menu.main.offsetWidth - 8) sub.style.left = Math.max(8, menu.main.offsetLeft - sub.offsetWidth + 4) + 'px';
    }
    function showMenu(items, at, keyboard) {
      closeMenu(false);
      const box = panel(items);
      box.tabIndex = -1;
      menu = { main: box, sub: null };
      menuLayer.classList.add('is-on');
      place(box, at.x, at.y);
      if (keyboard) box.querySelector('.fd-menu-row').focus({ preventScroll: true });
      else box.focus({ preventScroll: true });
    }

    function openWith(one) {
      const k = K(one);
      const others = OTHER_APPS[one.kind] || ['Text Editor'];
      return {
        g: 'link',
        label: 'Open with',
        sub: [
          { title: k.label + ' files' },
          { g: k.g, label: k.app, badge: 'default', run: () => say(`${one.name} opens in ${k.app}.`) },
          ...others.map((app) => ({ g: 'open', label: app, run: () => say(`${one.name} opens in ${app}, just this once.`) })),
        ],
      };
    }
    function trashItems(list) {
      return [
        { g: 'back', label: 'Restore', run: () => desk.restore(list) },
        { sep: true },
        { g: 'trash', label: 'Delete forever', danger: true, key: 'Del', run: () => desk.deleteForever(list) },
      ];
    }
    function openItemMenu(at, keyboard) {
      const list = desk.targets();
      if (!list.length) return openFolderMenu(at, keyboard);
      const one = list.length === 1 ? list[0] : null;
      if (state.path === 'trash:') return showMenu(trashItems(list), at, keyboard);
      const items = [];
      if (one) items.push({ g: 'open', label: 'Open', key: 'Enter', run: () => desk.openEntry(one) });
      if (one && !one.dir) items.push(openWith(one));
      if (one) items.push({ g: 'eye', label: 'Quick Look', key: 'Space', run: () => desk.openLook() });
      items.push({ sep: true });
      items.push({ g: 'tray_full', label: 'Add to shelf', key: 'Ctrl D', run: () => desk.addToShelf(list) });
      items.push({ g: 'copy', label: list.length === 1 ? 'Copy path' : 'Copy paths', key: 'Ctrl Shift C', run: () => desk.copyPath(list) });
      if (list.some((x) => PRINTABLE.has(x.kind))) items.push({ g: 'printer', label: 'Print', key: 'Ctrl P', run: () => desk.openPrint(list.filter((x) => PRINTABLE.has(x.kind))) });
      if (desk.canWrite()) {
        items.push({ sep: true });
        if (one) items.push({ g: 'rename', label: 'Rename', key: 'F2', run: () => desk.rename(one) });
        items.push({ g: 'trash', label: 'Move to Trash', key: 'Del', danger: true, run: () => desk.trash(list) });
      }
      showMenu(items, at, keyboard);
    }
    function openFolderMenu(at, keyboard) {
      const items = [];
      if (desk.canWrite()) items.push({ g: 'folder', label: 'New folder', key: 'Ctrl Shift N', run: () => desk.newFolder() });
      items.push({ g: 'check', label: 'Select all', key: 'Ctrl A', run: () => desk.selectAll() });
      if (!desk.isVirtual()) items.push({ g: 'copy', label: 'Copy folder path', run: () => say(`Copied ${tidy(state.path)} to the clipboard.`) });
      if (state.path === 'trash:') items.push({ g: 'trash', label: 'Empty Trash', danger: true, run: () => desk.confirmEmptyTrash() });
      showMenu(items, at, keyboard);
    }

    Object.assign(desk, { closeMenu, openItemMenu, openFolderMenu, hasMenu: () => !!menu });
  };
})();
