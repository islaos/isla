// The context menu's geometry and keyboard model as plain functions: row heights, placement that flips at the edges, and the next row a key lands on.

// MenuPanel.qml: width 236, padding 6, rows 32, separators 9 (a 1 px line
// inset 8), headers 24. ContextMenu.qml: 8 from the side edges, 14 from
// the bottom, the submenu overlapping the menu by 4 and 6 above its row.
export const menuSpec = {
  width: 236,
  padding: 6,
  radius: 14,
  row: 32,
  rowRadius: 9,
  separator: 9,
  header: 24,
  edge: 8,
  bottom: 14,
  subOverlap: 4,
  subLift: 6,
  glyphX: 8,
  glyphBox: 20,
  glyph: 16,
  text: 13,
  shortcut: 11,
  chevron: 14,
  right: 10,
};

export function rowHeight(item) {
  if (item.separator) return menuSpec.separator;
  if (item.header) return menuSpec.header;
  return menuSpec.row;
}

export function panelHeight(items) {
  return items.reduce((h, item) => h + rowHeight(item), 2 * menuSpec.padding);
}

// The top of row `i` inside the panel.
export function rowY(items, i) {
  return items.slice(0, i).reduce((y, item) => y + rowHeight(item), menuSpec.padding);
}

export const selectable = (item) => item && !item.separator && !item.header && item.enabled !== false && !item.disabled;

// The next selectable row from `from` going `dir` (1 or -1), wrapping.
export function step(items, from, dir) {
  const n = items.length;
  for (let k = 1; k <= n; k++) {
    const i = (((from + dir * k) % n) + n) % n;
    if (selectable(items[i])) return i;
  }
  return -1;
}

// The first row after `from` whose text starts with `letter` (typeahead,
// proposed).
export function typeahead(items, from, letter) {
  const n = items.length;
  const l = letter.toLowerCase();
  for (let k = 1; k <= n; k++) {
    const i = (from + k + n) % n;
    if (selectable(items[i]) && items[i].text.toLowerCase().startsWith(l)) return i;
  }
  return from;
}

// Where the menu goes for a press at (x, y) inside `bounds` ({width,
// height}): below and right of the point, flipped above when it would
// cross the bottom margin, slid left to stay 8 from the edge. `origin` is
// the corner nearest the point, for the scale-in.
export function place(x, y, height, bounds, width = menuSpec.width) {
  const s = menuSpec;
  const up = y + height > bounds.height - s.bottom && y - height >= s.edge;
  const left = Math.max(s.edge, Math.min(x, bounds.width - s.edge - width));
  const top = up ? y - height : Math.min(y, Math.max(s.edge, bounds.height - s.bottom - height));
  const originX = Math.max(0, Math.min(width, x - left));
  return { left, top, origin: `${originX}px ${up ? '100%' : '0'}` };
}

// The submenu beside row `i` of a menu placed at `main`: to the right,
// overlapping by 4, or flipped to the left when it would cross the edge.
export function placeSub(main, items, i, subItems, bounds, width = menuSpec.width) {
  const s = menuSpec;
  const right = main.left + width - s.subOverlap;
  const flip = right + width > bounds.width - s.edge;
  const left = flip ? main.left - width + s.subOverlap : right;
  const h = panelHeight(subItems);
  const top = Math.max(s.edge, Math.min(main.top + rowY(items, i) - s.subLift, bounds.height - s.bottom - h));
  return { left, top, origin: flip ? '100% 0' : '0 0' };
}
