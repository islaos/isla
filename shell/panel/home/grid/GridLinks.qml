// Where the grid's widgets lead: their glance or screen, their right-click menu, and the arrows between them.
import QtQuick
import qs.panel.home
import qs.panel.home.edit
import qs.services.state
import "../layout/ops.js" as Ops

QtObject {
    id: links

    required property var grid
    readonly property WidgetRows rows: WidgetRows {}

    function open(id) {
        const deck = grid.deck;
        if (!deck || !grid.byId[id])
            return;
        if (id === "notifications")
            deck.hub.run(() => deck.openScreen("notifications"));
        else if (id === "apps")
            IslaState.openLauncher(grid.screenName);
        else
            deck.hub.open({
                key: id,
                id: id,
                kind: "glance",
                data: null
            });
    }

    function openMenu(cell, x, y) {
        grid.menu.showWidget(cell, x, y, rows.list(grid.edit, cell.item));
    }

    // The keyboard's arrows: the index of the widget that way, -1 at the edge.
    function neighbor(index, key) {
        const dx = key === Qt.Key_Right ? 1 : key === Qt.Key_Left ? -1 : 0;
        const dy = key === Qt.Key_Down ? 1 : key === Qt.Key_Up ? -1 : 0;
        const id = Ops.neighbor(Widgets.specs, grid.list, grid.ordered[index].id, dx, dy);
        return grid.ordered.findIndex(i => i.id === id);
    }
}
