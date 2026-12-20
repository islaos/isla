pragma ComponentBehavior: Bound

// The overview card's body: one MonitorSection per monitor, stacked.
import QtQuick
import Quickshell
import "../overview.js" as Plan

// Stable while kept: a monitor coming or going makes or drops its own
// section only, and a workspace its own cell (MonitorSection's
// ScriptModel). `monitors` is empty while the grid is not built.
Column {
    id: sections

    property var monitors: []
    property var firsts: []
    property int built: 0
    property bool labelled: false
    property real cell: 0
    property bool capturing: false
    property var queue: null
    property var ghost: null

    spacing: Plan.sectionGap

    Repeater {
        model: ScriptModel {
            values: sections.monitors
        }

        delegate: MonitorSection {
            required property var modelData
            required property int index

            monitor: modelData
            first: sections.firsts[index] ?? 0
            built: sections.built
            labelled: sections.labelled
            cell: sections.cell
            capturing: sections.capturing
            queue: sections.queue
            ghost: sections.ghost
        }
    }
}
