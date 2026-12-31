// The hub's keyboard sections, top to bottom (HubKeys.group).
import QtQuick

QtObject {
    id: groups

    // The hub (ExpandedView).
    required property var panel

    readonly property var list: {
        const p = panel, keys = p.keys, grid = p.grid;
        const apps = grid.apps?.count ?? 0, notes = grid.history?.count ?? 0;
        const trays = p.tray.stops + p.tools.count;
        return [keys.group("status", 3, 3, i => p.buttons.activate(i)), keys.group("live", p.strip.shown, p.strip.shown, i => p.strip.activate(i)), keys.group("widgets", grid.count, 1, i => grid.links.open(grid.ordered[i].id), null, (i, key) => grid.links.neighbor(i, key)), keys.group("apps", apps, grid.apps?.cols ?? 1, i => grid.apps.activate(i)), keys.group("notifications", p.menuItem === null ? notes : 0, 1, i => grid.history.activate(i)), keys.group("tray", trays, trays, i => i < p.tray.stops ? p.tray.activate(i) : p.tools.activate(i - p.tray.stops))]; // i18n: not text
    }
}
