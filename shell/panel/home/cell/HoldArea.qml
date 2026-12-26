// Press and hold on a widget, over its controls too: enters edit mode with the widget already in hand.
import QtQuick

Item {
    id: area

    required property var cell
    readonly property var edit: cell.grid.edit
    // This press became the hold, and drives the drag until it ends.
    property bool held: false
    property point start

    function moved() {
        const scene = handler.point.scenePosition;
        if (held)
            cell.grid.drags.dragTo(cell, start, scene);
        else if (timer.running && Math.hypot(scene.x - handler.point.scenePressPosition.x, scene.y - handler.point.scenePressPosition.y) > 8)
            timer.stop();
    }

    function ended() {
        timer.stop();
        if (held)
            cell.grid.drags.release();
        held = false;
    }

    PointHandler {
        id: handler

        acceptedButtons: Qt.LeftButton
        enabled: !area.edit.editing || area.held
        onActiveChanged: active ? timer.restart() : area.ended()
        onPointChanged: if (active)
            area.moved()
    }

    Timer {
        id: timer

        interval: 450
        onTriggered: {
            area.held = true;
            area.start = area.cell.grid.drags.mapFromItem(null, handler.point.scenePosition.x, handler.point.scenePosition.y);
            area.edit.enter(area.cell.wid);
            area.cell.grid.drags.drag.lift(area.cell.wid, area.start, Qt.point(area.cell.x, area.cell.y));
        }
    }
}
