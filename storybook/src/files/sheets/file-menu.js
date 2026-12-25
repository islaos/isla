// The Files right click menus for the kit ContextMenu: an item (or a selection), an item in the Trash, the folder's background, and the toolbar's view options.
import { glyphs } from '../../kit/core/glyphs.js';
import { countOf } from '../data/format.js';

// ItemMenu.qml:100-110 and DeskMenus.qml:120-130. Proposed: one header
// naming what the menu acts on ("3 items" for a selection), Open with as
// a submenu, Move to Trash last and in danger; in the Trash, Restore
// first and Delete forever in danger.
export function itemMenu(items, inTrash = false) {
  const head = { header: items.length === 1 ? items[0].name : countOf(items.length) };
  const props = {
    text: 'Properties',
    glyph: glyphs.information,
    shortcut: 'Alt Enter',
    action: 'info',
    enabled: items.length === 1,
  };
  if (inTrash) {
    return [
      head,
      { text: 'Restore', glyph: 0xf099b, action: 'restore' },
      { text: 'Delete forever', glyph: 0xf05e8, danger: true, action: 'forever' },
      { separator: true },
      props,
    ];
  }
  const one = items.length === 1;
  const media = one && (items[0].kind === 'image' || items[0].kind === 'video');
  return [
    head,
    { text: 'Open', glyph: glyphs.openInNew, shortcut: 'Enter', action: 'open', enabled: one },
    {
      text: 'Open with',
      glyph: 0xf03cc,
      enabled: one,
      sub: [
        { text: media ? 'Isla Viewer' : 'Text Editor', checked: true, action: 'open' },
        { text: 'Other app', action: 'other' },
      ],
    },
    { text: 'Quick Look', glyph: 0xf0208, shortcut: 'Space', action: 'look', enabled: one },
    { separator: true },
    { text: 'Copy', glyph: 0xf018f, shortcut: 'Ctrl C', action: 'copy' },
    { text: 'Cut', glyph: 0xf0190, shortcut: 'Ctrl X', action: 'cut' },
    { text: 'Copy path', glyph: glyphs.link, action: 'copyPath', enabled: one },
    { text: 'Compress', glyph: 0xf05c4, action: 'compress' },
    { separator: true },
    { text: 'Rename', glyph: 0xf03eb, shortcut: 'F2', action: 'rename', enabled: one },
    props,
    { separator: true },
    { text: 'Move to Trash', glyph: glyphs.trash, shortcut: 'Del', danger: true, action: 'trash' },
  ];
}

// The folder's background: new folder, paste, select all, hidden files.
export function backgroundMenu(st, count) {
  return [
    { header: 'This folder' },
    {
      text: 'New folder',
      glyph: 0xf0257,
      shortcut: 'Ctrl Shift N',
      action: 'newFolder',
      enabled: st.path !== 'trash' && st.path !== 'recent',
    },
    { text: 'Paste', glyph: 0xf0192, shortcut: 'Ctrl V', action: 'paste', enabled: false },
    { text: 'Select all', glyph: glyphs.check, shortcut: 'Ctrl A', action: 'selectAll', enabled: count > 0 },
    { separator: true },
    ...viewMenu(st),
  ];
}

// The toolbar's View options: sort as checked rows, then hidden files.
export function viewMenu(st) {
  const sort = (id, text) => ({ text, checked: st.sort === id, action: `sort-${id}` });
  return [
    { header: 'Sort by' },
    sort('name', 'Name'),
    sort('modified', 'Modified'),
    sort('size', 'Size'),
    { separator: true },
    { text: 'Show hidden files', checked: st.hidden, shortcut: 'Ctrl H', action: 'hidden' },
  ];
}
