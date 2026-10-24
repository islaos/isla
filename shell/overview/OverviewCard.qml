pragma ComponentBehavior: Bound

// The overview's card (HANDOFF "Overlay dialog", as the switcher's): the sheet with a hairline ring and a deep shadow, the head over one section per monitor, each a grid of its workspaces.
import QtQuick
import QtQuick.Effects
import Quickshell
import Quickshell.Hyprland
import qs.overview.grid
import qs.services.state
import "overview.js" as Plan

Rectangle {
    id: card

    // Overview.monitors on the overview's monitor, else empty: the other
    // monitors' cards build nothing.
    property var monitors: []
    // The windows capture (one frame each, in turn) while this is on.
    property bool capturing: false
    // The overview is up here (not fading out), and its open has come to
    // rest (OverlayMotion.settled).
    property bool up: false
    property bool settled: false
    // The captures may start: the open settled, or its guard ran out.
    property bool released: false
    // The height the card may take on its monitor.
    property real room: 984

    // Each monitor's workspace count and shape, for the cell size.
    readonly property var shapes: monitors.map(m => ({
                count: Plan.workspacesOf(Hyprland.workspaces.values, m).length,
                aspect: Plan.aspectOf(Plan.screenOf(Quickshell.screens, m.name))
            }))
    readonly property bool labelled: monitors.length > 1
    // Paddings (20, as the switcher's card, not the dialog's 24: the
    // grid wants the room), the head and its gap, and the monitors' names.
    readonly property real fixed: 40 + 40 + 16 + (labelled ? monitors.length * Plan.labelHeight : 0)
    readonly property real cell: Plan.cellWidth(shapes, room, fixed)
    readonly property real gridWidth: Math.max(0, ...shapes.map(s => {
        const n = Plan.colsOf(s.count);
        return n * cell + (n - 1) * Plan.gap;
    }))

    width: Math.max(680, gridWidth + 40)
    height: column.implicitHeight + 40
    radius: 34
    color: Theme.sheet
    border.width: 1
    border.color: Theme.line

    // A drag cut short (Esc, a card, the overview closing under it)
    // leaves nothing held, and a closed overview no capture waiting.
    onUpChanged: {
        released = false;
        if (!up)
            ghost.release();
    }
    onMonitorsChanged: {
        ghost.release();
        if (monitors.length === 0)
            captures.clear();
    }
    // The open has settled (OverlayMotion.settled): the captures start,
    // and stay started until the overview closes.
    onSettledChanged: if (settled && up)
        released = true

    CaptureQueue {
        id: captures

        open: card.released
    }

    // The guard: the captures start 600 ms after the open at the latest,
    // should the springs never come to rest.
    Timer {
        interval: 600
        running: card.up && !card.released
        onTriggered: card.released = true
    }

    RectangularShadow {
        anchors.fill: parent
        z: -1
        radius: card.radius
        blur: 80
        offset.y: 24
        color: Theme.shadow
    }

    Column {
        id: column

        x: 20
        y: 20
        width: card.width - 40
        spacing: 16

        OverviewHead {
            width: parent.width
        }

        Column {
            spacing: Plan.sectionGap

            // Stable while it shows: a workspace coming or going rebuilds
            // no other cell (MonitorSection's ScriptModel).
            Repeater {
                model: card.monitors

                delegate: MonitorSection {
                    required property var modelData

                    monitor: modelData
                    labelled: card.labelled
                    cell: card.cell
                    capturing: card.capturing
                    queue: captures
                    ghost: ghost
                }
            }
        }
    }

    DragGhost {
        id: ghost
    }
}
