// The Files app's geometry in one place: the frame, the sidebar, the toolbar, the list and grid cells, so the views, the drag layer and the Viewer's zoom agree on where an item is.

// FilesView.qml:34-39 the app 1040 x 680 radius 28; :40 the sidebar 200
// wide; DeskFrame.qml:34 the main column 12 after it; DeskToolbar.qml:17
// the toolbar 40 high; StatusLine.qml the status line 30 high.
// Proposed: the sidebar inset 12 on the frame (it floats on `raised`
// inside the sheet like the mock), the body 572 high so nothing scrolls
// under the status line.
export const appBox = { width: 1040, height: 680, radius: 28 };
export const frame = {
  inset: 12,
  sidebar: 200,
  mainX: 224,
  mainW: 800,
  toolbarY: 12,
  toolbar: 40,
  bodyY: 62,
  bodyH: 572,
  statusY: 640,
  status: 30,
  delays: { sidebar: 60, toolbar: 120, body: 170, status: 220 },
};

// FileList.qml:25-34 the header 28 with Size 96 and Modified 116;
// FileRow.qml:44-169 rows 40 high, radius 10, the icon 20 at x 12.
export const listSpec = {
  header: 28,
  row: 40,
  radius: 10,
  icon: 20,
  iconX: 12,
  size: 96,
  date: 116,
  name: 14,
  meta: 12,
  inset: 4,
};

// FileGrid.qml:28-141 columns floor(w / 138), cells 156 high, the ring
// radius 14 and w * 0.78 high, the thumbnail inset 5 radius 10, labels 12
// px on two lines. In 800 that is 5 columns of 160.
export const gridSpec = {
  minCell: 138,
  cell: 156,
  ringX: 8,
  ringY: 4,
  ringRatio: 0.78,
  ringRadius: 14,
  thumbInset: 5,
  thumbRadius: 10,
  label: 12,
  labelGap: 6,
  selectedBorder: 3,
};

export const columnsOf = (width) => Math.max(1, Math.floor(width / gridSpec.minCell));

// The grid cell of the `index`th item in a body `width` wide: the cell,
// its ring and its thumbnail, in body coordinates.
export function cellOf(index, width = frame.mainW) {
  const g = gridSpec;
  const cols = columnsOf(width);
  const w = width / cols;
  const x = (index % cols) * w;
  const y = Math.floor(index / cols) * g.cell;
  const ring = { x: x + g.ringX, y: y + g.ringY, w: w - g.ringX * 2, h: Math.round((w - g.ringX * 2) * g.ringRatio) };
  const thumb = {
    x: ring.x + g.thumbInset,
    y: ring.y + g.thumbInset,
    w: ring.w - g.thumbInset * 2,
    h: ring.h - g.thumbInset * 2,
  };
  return { x, y, w, h: g.cell, ring, thumb };
}

// The list row of the `index`th item: {y, h} under the header.
export const rowOf = (index) => ({ y: listSpec.header + listSpec.inset + index * listSpec.row, h: listSpec.row });

// A thumbnail's rect relative to the island body's top centre, for the
// Viewer's zoom from it (the body narrows as the island turns into the
// Viewer, so a centre-relative x survives the resize).
export function thumbFromCentre(index) {
  const t = cellOf(index).thumb;
  return { dx: frame.mainX + t.x - appBox.width / 2, y: frame.bodyY + t.y, w: t.w, h: t.h };
}
