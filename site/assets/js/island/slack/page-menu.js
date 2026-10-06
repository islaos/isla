// Isla's right-click menu on a web app's page (PageMenu.qml on MenuPanel): spelling, edit or page entries.
(function () {
  'use strict';

  const { h, glyph } = window.Isla;

  // PageMenu.qml's entries for a text field: up to five suggestions for
  // the misspelled word, then the edit entries, shortcuts spelled as the
  // Desk's menus spell them.
  function fieldEntries(suggestions, fix) {
    const edit = [
      ['Undo', 'undo', 'Ctrl Z'],
      ['Redo', 'redo', 'Ctrl Shift Z', true],
      null,
      ['Cut', 'cut', 'Ctrl X'],
      ['Copy', 'copy', 'Ctrl C'],
      ['Paste', 'paste', 'Ctrl V'],
      ['Paste as plain text', 'paste_plain', 'Ctrl Shift V'],
      ['Select all', 'select_all', 'Ctrl A'],
    ].map((r) => (r ? { text: r[0], glyph: r[1], shortcut: r[2], disabled: !!r[3] } : { separator: true }));
    const spelling = suggestions.slice(0, 5).map((word) => ({ text: word, glyph: 'spellcheck', run: () => fix(word) }));
    return spelling.length ? spelling.concat([{ separator: true }], edit) : edit;
  }

  // Anywhere else on the page: Back, Forward and Reload.
  function pageEntries() {
    return [
      { text: 'Back', glyph: 'back' },
      { text: 'Forward', glyph: 'forward', disabled: true },
      { text: 'Reload', glyph: 'refresh' },
    ];
  }

  function item(entry, close) {
    if (entry.separator) return h('div', 'sk-msep', null);
    const b = h('button', 'sk-mi', [glyph(entry.glyph), h('span', 'sk-mi-text', entry.text), entry.shortcut ? h('span', 'sk-mi-key', entry.shortcut) : null]);
    b.type = 'button';
    b.setAttribute('role', 'menuitem');
    if (entry.disabled) b.setAttribute('aria-disabled', 'true');
    b.addEventListener('click', () => {
      if (entry.disabled) return;
      close(true);
      if (entry.run) entry.run();
    });
    b.addEventListener('pointerenter', () => !entry.disabled && b.focus({ preventScroll: true }));
    return b;
  }

  // Arrows walk the enabled rows, Esc closes and gives the focus back.
  function menuKeys(el, close) {
    el.addEventListener('keydown', (e) => {
      const rows = Array.from(el.querySelectorAll('.sk-mi:not([aria-disabled])'));
      const at = rows.indexOf(document.activeElement);
      if (e.key === 'ArrowDown' || e.key === 'ArrowUp') {
        const step = e.key === 'ArrowDown' ? 1 : -1;
        rows[(at + step + rows.length) % rows.length].focus({ preventScroll: true });
      } else if (e.key === 'Escape' || e.key === 'Tab') close(true);
      else return;
      e.preventDefault();
      e.stopPropagation();
    });
  }

  // The menu on `host` (the page frame, in the island's unscaled pixels):
  // 264 wide, radius 14, padding 6, rows 32. `open(x, y, entries)` places
  // it at the pointer, above it when it would run off the bottom.
  function pageMenu(host) {
    const el = h('div', 'sk-menu');
    el.setAttribute('role', 'menu');
    el.setAttribute('aria-label', 'Page menu');
    el.hidden = true;
    let back = null;
    const outside = (e) => !el.contains(e.target) && close(false);
    function close(refocus) {
      if (el.hidden) return;
      el.hidden = true;
      document.removeEventListener('pointerdown', outside, true);
      if (refocus && back) back.focus({ preventScroll: true });
    }
    function open(x, y, entries) {
      back = document.activeElement;
      el.replaceChildren(...entries.map((e) => item(e, close)));
      el.hidden = false;
      el.classList.remove('is-in');
      void el.offsetWidth;
      el.classList.add('is-in');
      const room = { w: host.clientWidth, h: host.clientHeight };
      const left = Math.max(8, Math.min(x, room.w - el.offsetWidth - 8));
      const top = y + el.offsetHeight + 8 > room.h ? Math.max(8, y - el.offsetHeight) : y;
      el.style.left = left + 'px';
      el.style.top = top + 'px';
      document.addEventListener('pointerdown', outside, true);
      const first = el.querySelector('.sk-mi:not([aria-disabled])');
      if (first) first.focus({ preventScroll: true });
    }
    menuKeys(el, close);
    host.append(el);
    return { el, open, close };
  }

  Object.assign(window.IslaParts.slack, { pageMenu, fieldEntries, pageEntries });
})();
