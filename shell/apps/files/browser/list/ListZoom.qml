// Ctrl+wheel over the Desk's list steps the size of its previews, and any step keeps the same row in place.
import QtQuick

// Declared inside the ListView, so it sees the wheel before the view scrolls.
WheelHandler {
    id: handler

    required property ListView view
    // The DeskZoom, and the index of the entry under the cursor.
    required property var zoom
    required property int current

    // Wheel travel not yet turned into a step (a touchpad sends little at a time).
    property real travel: 0
    // The height the list is laid out for.
    property int laidOut: 0
    readonly property int rowHeight: zoom.rowHeight

    acceptedDevices: PointerDevice.Mouse | PointerDevice.TouchPad
    acceptedModifiers: Qt.ControlModifier
    onWheel: event => {
        travel += event.angleDelta.y;
        if (Math.abs(travel) < 120)
            return;
        zoom.step(travel > 0 ? "in" : "out");
        travel = 0;
    }

    // The row to hold and where its middle was in the view, until the rows
    // have their new height.
    property var held: null

    Component.onCompleted: laidOut = rowHeight
    onRowHeightChanged: {
        if (held === null && laidOut > 0 && view.count > 0)
            held = anchor(laidOut);
        laidOut = rowHeight;
        Qt.callLater(settle);
    }

    // The row that stays put: the current one while it is on screen, else
    // the one in the middle.
    function anchor(old) {
        const top = view.contentY - view.originY;
        const at = current * old - top;
        const seen = current >= 0 && at > -old && at < view.height;
        const row = seen ? current : Math.min(view.count - 1, Math.floor((top + view.height / 2) / old));
        return {
            "row": row,
            "middle": (row + 0.5) * old - top
        };
    }

    function settle() {
        const kept = held;
        held = null;
        if (kept === null || kept.row >= view.count)
            return;
        view.forceLayout();
        // The ends go by the view itself: originY and contentHeight are
        // estimates while some rows still count at their old height.
        const top = (kept.row + 0.5) * rowHeight - kept.middle;
        if (top <= 0) {
            view.positionViewAtBeginning();
        } else if (top >= view.count * rowHeight - view.height) {
            view.positionViewAtEnd();
        } else {
            view.positionViewAtIndex(kept.row, ListView.Beginning);
            view.contentY = view.itemAtIndex(kept.row).y + rowHeight / 2 - kept.middle;
        }
        // A row held at an edge shows whole.
        view.positionViewAtIndex(kept.row, ListView.Contain);
    }
}
