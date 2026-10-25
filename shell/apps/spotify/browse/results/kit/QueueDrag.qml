// Isla's queued rows in the browser list: the drag that reorders them and the collapse that removes one.
import QtQuick

// Rows are 48 tall. While the queued row at `dragIndex` is dragged by
// `dragDy`, the other queued rows make room (shiftOf); on drop the list
// reports the move. A removed row collapses for 200 ms, then the list
// reports it and the browser commits.
QtObject {
    id: drag

    property var rows: []
    // Only the Queue page has Isla's queued rows; other lists skip the scan.
    property bool active: false
    property int dragIndex: -1
    property real dragDy: 0
    property int removing: -1

    readonly property var queuedIndexes: active ? rows.map((r, i) => r.inQueue !== undefined ? i : -1).filter(i => i >= 0) : []

    signal moveQueued(int from, int to)
    signal removeQueued(int queueIndex)

    readonly property Timer _commit: Timer {
        interval: 200
        onTriggered: {
            if (drag.removing >= 0)
                drag.removeQueued(drag.rows[drag.removing].inQueue);
        }
    }

    function reset() {
        removing = -1;
        dragIndex = -1;
    }

    // Collapses Isla's queued row at list index i, then reports it.
    function removeAt(i) {
        if (i < 0 || !rows[i] || rows[i].inQueue === undefined || removing >= 0)
            return;
        removing = i;
        _commit.restart();
    }

    function slotOf(from) {
        return Math.max(0, Math.min(queuedIndexes.length - 1, Math.round(from + dragDy / 48)));
    }

    // The slot offset of row i while the queued row at dragIndex is dragged
    // (the others make room) or while a row above it collapses.
    function shiftOf(i) {
        if (removing >= 0)
            return i > removing ? -48 : 0;
        if (dragIndex < 0 || !rows[i] || rows[i].inQueue === undefined)
            return 0;
        const from = queuedIndexes.indexOf(dragIndex);
        const at = queuedIndexes.indexOf(i);
        const order = queuedIndexes.map((_, j) => j).filter(j => j !== from);
        order.splice(slotOf(from), 0, from);
        return (order.indexOf(at) - at) * 48;
    }

    function moved(i, dy) {
        dragIndex = i;
        dragDy = dy;
    }

    function drop() {
        const from = queuedIndexes.indexOf(dragIndex);
        const slot = slotOf(from);
        dragIndex = -1;
        dragDy = 0;
        if (slot !== from)
            moveQueued(from, slot);
    }
}
