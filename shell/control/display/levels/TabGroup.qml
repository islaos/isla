// A monitor tab's group: the illustration on top, then the rows, which are its keyboard stops.
import QtQuick
import qs.control.display.stage
import qs.control.parts
import qs.ui.motion

// `all` are the rows in order; those the monitor answers are the stops.
// The focused one is told through its `focused`.
Group {
    id: group

    property var monitor: null
    property var all: []
    property int focusIndex: -1
    // A level above the tabs is being dragged.
    property bool levelDragged: false

    readonly property var stopRows: all.filter(row => row.present)
    readonly property int stops: stopRows.length
    readonly property bool dragging: levelDragged || stopRows.some(row => row.dragging === true)

    function activate(i) {
        stopRows[i]?.press();
    }

    function adjust(i, dir) {
        if (!stopRows[i])
            return false;
        stopRows[i].adjust(dir);
        return true;
    }

    onFocusIndexChanged: stopRows.forEach((row, i) => row.focused = i === focusIndex)

    HoverHandler {
        id: hover
    }

    MonitorStage {
        monitor: group.monitor
        dragged: group.dragging
        gate: MotionGate {
            item: group
            hovered: hover.hovered
            focused: group.focusIndex >= 0
            watched: group.monitor?.controls
        }
    }
}
