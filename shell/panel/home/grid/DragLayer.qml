// The grid's side of a drag: the drop slot, the pointer mapped onto the grid, and scrolling near its edges.
import QtQuick
import qs.services.state

Item {
    id: layer

    required property var grid
    required property var scroll
    readonly property var drag: grid.edit.drag
    readonly property var slot: drag.moving ? grid.byId[drag.target] ?? null : null
    // The last pointer position, in window space.
    property point at

    function local(item, mouse) {
        return layer.mapFromItem(item, mouse.x, mouse.y);
    }

    function dragTo(cell, start, scene) {
        const p = layer.mapFromItem(null, scene.x, scene.y);
        at = scene;
        if (!drag.moving && Math.hypot(p.x - start.x, p.y - start.y) > 4)
            drag.lift(cell.wid, start, Qt.point(cell.x, cell.y));
        drag.follow(p, grid.pitchX, grid.pitchY);
    }

    function release() {
        if (drag.moving)
            drag.drop();
    }

    function stretch(wid, scene) {
        const p = layer.mapFromItem(null, scene.x, scene.y), item = grid.byId[wid];
        drag.stretch(wid, (p.x - item.x * grid.pitchX + grid.gap) / grid.pitchX, (p.y - item.y * grid.pitchY + grid.gap) / grid.pitchY);
    }

    Timer {
        interval: 16
        repeat: true
        running: layer.drag.moving
        onTriggered: {
            const y = layer.scroll.mapFromItem(null, layer.at.x, layer.at.y).y;
            const step = y > layer.scroll.height - 44 ? 7 : y < 44 ? -7 : 0;
            const max = layer.scroll.contentHeight - layer.scroll.height;
            const next = Math.max(0, Math.min(max, layer.scroll.contentY + step));
            if (step !== 0 && next !== layer.scroll.contentY) {
                layer.scroll.contentY = next;
                layer.drag.follow(layer.mapFromItem(null, layer.at.x, layer.at.y), layer.grid.pitchX, layer.grid.pitchY);
            }
        }
    }

    Rectangle {
        visible: layer.slot !== null
        x: layer.slot ? layer.slot.x * layer.grid.pitchX : 0
        y: layer.slot ? layer.slot.y * layer.grid.pitchY : 0
        width: layer.slot ? layer.grid.span(layer.slot).w * layer.grid.pitchX - layer.grid.gap : 0
        height: layer.slot ? layer.grid.span(layer.slot).h * layer.grid.pitchY - layer.grid.gap : 0
        radius: 18
        color: Theme.accentTint
        border.width: 2
        border.color: Theme.accent
        opacity: 0.75
    }

    FoldLine {
        y: layer.grid.foldY
        visible: layer.grid.edit.editing && layer.grid.fullHeight > layer.grid.foldY + 10
    }
}
