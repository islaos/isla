// The hub's geometry as ExpandedView.qml stacks it: each section's y, height and reveal delay, and the sheet's height, from what the hub holds.

// ExpandedView.qml:30-31, 129-130: pad 16, sections 12 apart, 420 wide,
// radius 34; a section is inset 12 each side (HubSection, L319-323).
export const hubSpec = {
  width: 420,
  radius: 34,
  pad: 16,
  gap: 12,
  inset: 12,
  header: 50,
  status: 40,
  tray: 40,
  media: 106,
  tile: { height: 48, gap: 8, cols: 3, radius: 16 },
  apps: { inset: 4, diameter: 32, spacing: 8, radiusMax: 20 },
  // NotificationHistory.qml:28-36, 65: a 40 header, 52 rows, 6 below.
  notification: { header: 40, row: 52, foot: 6 },
  tools: { button: 32, spacing: 4, tray: { inset: 8, spacing: 2, button: 30, icon: 18 } },
  sectionFromScale: 0.97,
  // Reveal delays in ms (ExpandedView.qml:143, 159, 177, 194, 212, 229, 245, 274).
  delays: { header: 70, status: 110, live: 120, media: 140, glances: 150, apps: 160, tools: 170, notifications: 200 },
  // The glances show at most two rows; the rest fold into a "+N" tile (proposed).
  glanceRows: 2,
};

export const sectionWidth = hubSpec.width - 2 * hubSpec.inset;

// Rows of the app pill at the section width (AppGrid.qml:34-40).
export function appGeometry(count, width = sectionWidth) {
  const a = hubSpec.apps;
  const cols = Math.max(1, Math.floor((width - 2 * a.inset + a.spacing) / (a.diameter + a.spacing)));
  const rows = Math.max(1, Math.ceil(count / cols));
  return { cols, rows, height: rows * a.diameter + (rows - 1) * a.spacing + 2 * a.inset };
}

// The glance tiles shown and the hidden count behind "+N" (HubGrid.qml:24-39).
export function glanceGeometry(count) {
  const t = hubSpec.tile;
  const room = t.cols * hubSpec.glanceRows;
  const shown = count > room ? room - 1 : count;
  const tiles = count > room ? room : count;
  const rows = Math.ceil(tiles / t.cols);
  return { shown, more: count - shown, tiles, rows, height: rows ? rows * t.height + (rows - 1) * t.gap : 0 };
}

// Every section's y and height, and the sheet's height
// (ExpandedView.qml:34-39, 131). `content`: {media, glances, apps,
// notifications, expanded} counts or flags.
export function hubLayout({ media = true, glances = 0, apps = 0, notifications = 0, expanded = false }) {
  const { pad, gap } = hubSpec;
  const grid = glanceGeometry(glances);
  const dock = appGeometry(apps);
  const n = hubSpec.notification;
  // Two rows, one beside a two-row dock, three when expanded (:29-36).
  const rows = Math.min(notifications, expanded ? 3 : dock.rows > 1 ? 1 : 2);
  // An empty history keeps one row for its empty line (proposed).
  const historyH = n.header + Math.max(1, rows) * n.row + n.foot;
  const mediaY = pad + hubSpec.header + gap;
  const gridY = mediaY + (media ? hubSpec.media + gap : 0);
  const appsY = gridY + (grid.tiles ? grid.height + gap : 0);
  const toolsY = appsY + dock.height + gap;
  const historyY = toolsY + hubSpec.tray + gap;
  return {
    grid,
    dock,
    rows,
    sections: {
      media: { y: mediaY, h: hubSpec.media, shown: media },
      glances: { y: gridY, h: grid.height, shown: grid.tiles > 0 },
      apps: { y: appsY, h: dock.height, shown: true },
      tools: { y: toolsY, h: hubSpec.tray, shown: true },
      notifications: { y: historyY, h: historyH, shown: true },
    },
    height: historyY + historyH + gap,
  };
}
