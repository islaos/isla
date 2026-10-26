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

    // Every monitor, left to right (Overview.arranged): the card is laid
    // out from them while closed too, so its window is sized before it
    // opens. Overview.monitors on the overview's monitor, else empty:
    // only that card builds its grid.
    property var arranged: []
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

    // What the card is laid out from: the grid's monitors once built (a
    // monitor plugged in while it shows adds no section), else every one.
    readonly property var laidOut: monitors.length > 0 ? monitors : arranged
    // The layout, held while closed: the monitors its sections show, and
    // each one's workspace count and shape for the cell size. A
    // workspace or monitor coming or going then changes nothing in the
    // kept surface, which draws no frame; it all catches up together as
    // the overview opens (the open after such a change resizes it).
    property var layout: ({
            monitors: [],
            shapes: []
        })

    Binding on layout {
        when: card.capturing
        value: card.measure()
        restoreMode: Binding.RestoreNone
    }

    function measure() {
        return {
            monitors: laidOut,
            shapes: laidOut.map(m => ({
                        count: Plan.workspacesOf(Hyprland.workspaces.values, m).length,
                        aspect: Plan.aspectOf(Plan.screenOf(Quickshell.screens, m.name))
                    }))
        };
    }

    Component.onCompleted: layout = measure()
    readonly property var shapes: layout.shapes
    readonly property bool labelled: layout.monitors.length > 1
    // Paddings (20, as the switcher's card, not the dialog's 24: the
    // grid wants the room), the head and its gap, and the monitors' names.
    readonly property real fixed: 40 + 40 + 16 + (labelled ? layout.monitors.length * Plan.labelHeight : 0)
    readonly property real cell: Plan.cellWidth(shapes, room, fixed)
    readonly property real gridWidth: Math.max(0, ...shapes.map(s => {
        const n = Plan.colsOf(s.count);
        return n * cell + (n - 1) * Plan.gap;
    }))

    width: Math.max(680, gridWidth + 40)
    height: Plan.cardHeight(shapes, cell, labelled)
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
        if (monitors.length === 0) {
            captures.clear();
            built = 0;
        }
    }

    // The cells are built a few per frame (buildMore, on each of the
    // overlay's frames while `building`), in the card's order: building
    // them all in one turn held a frame of the open for 10 ms and more at
    // 1 GHz. `built` cells may exist; a section's cells start at its
    // `firsts` entry.
    property int built: 0
    readonly property var firsts: shapes.map((s, i) => shapes.slice(0, i).reduce((n, t) => n + t.count, 0))
    readonly property int total: shapes.reduce((n, s) => n + s.count, 0)
    readonly property bool building: monitors.length > 0 && built < total

    // Cells until about 1.5 ms have gone (at least one), the clock read
    // after each: performance.now(), sub-millisecond, else Date.now().
    function buildMore() {
        if (!building)
            return;
        const end = now() + 1.5;
        do
            built++;
        while (built < total && now() < end);
    }

    function now() {
        return typeof performance !== "undefined" ? performance.now() : Date.now();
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

            // Stable while kept: a monitor coming or going makes or drops
            // its own section only, and a workspace its own cell
            // (MonitorSection's ScriptModel).
            Repeater {
                model: ScriptModel {
                    values: card.monitors.length > 0 ? card.layout.monitors : []
                }

                delegate: MonitorSection {
                    required property var modelData
                    required property int index

                    monitor: modelData
                    first: card.firsts[index] ?? 0
                    built: card.built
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
