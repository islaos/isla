// One widget on the grid: its card and content, lifted and jiggling in edit mode, gliding when the layout moves.
import QtQuick
import qs.panel.home
import qs.panel.home.grid
import qs.panel.home.edit
import "../edit/sizes.js" as Sizes
import qs.panel.hub
import qs.services.state
import qs.ui.wave
import "../layout/layout.js" as Layout

Item {
    id: cell

    required property string wid
    required property var grid

    readonly property var item: grid.byId[wid] ?? null
    readonly property var def: Widgets.def(wid)
    readonly property var span: item ? Layout.dim(Widgets.specs, item) : null
    readonly property alias content: face.content
    readonly property bool editing: grid.edit.editing
    readonly property bool dragged: grid.edit.drag.moving && grid.edit.drag.target === wid
    // Placed once, it glides from then on.
    property bool settled: false

    x: dragged ? grid.edit.drag.x : item ? item.x * grid.pitchX : x
    y: dragged ? grid.edit.drag.y : item ? item.y * grid.pitchY : y
    z: dragged ? 20 : 0
    width: span ? span.w * grid.pitchX - grid.gap : width
    height: span ? span.h * grid.pitchY - grid.gap : height

    Accessible.role: Accessible.Grouping
    Accessible.name: def && item ? qsTrId("panel.homeCell.columnRow").arg(def.label).arg(Sizes.name(item.size)).arg(item.x + 1).arg(item.y + 1) : ""

    Component.onCompleted: settled = true

    Behavior on x {
        enabled: cell.settled && !cell.dragged && !Theme.reducedMotion
        GlideAnimation {}
    }
    Behavior on y {
        enabled: cell.settled && !cell.dragged && !Theme.reducedMotion
        GlideAnimation {}
    }

    CellFace {
        id: face

        anchors.fill: parent
        cell: cell
        scale: cell.dragged ? 1.05 : 1

        Behavior on scale {
            enabled: !Theme.reducedMotion
            NumberAnimation {
                duration: 160
                easing.type: Easing.OutCubic
            }
        }
    }

    // The pill's edit wobble, smaller the wider the widget; the selected one holds still.
    WaveLoop {
        readonly property real tilt: !cell.span ? 0 : cell.span.w * cell.span.h === 1 ? 1.3 : cell.span.w <= 2 ? 0.8 : 0.3

        target: face
        prop: "rotation"
        keys: [-tilt, tilt, -tilt]
        durations: [250, 250]
        easings: [Easing.InOutSine, Easing.InOutSine]
        delay: cell.wid.length * 37 % 250
        rest: 0
        running: cell.editing && !cell.dragged && cell.grid.edit.selected !== cell.wid && cell.grid.live && !Theme.reducedMotion
    }

    HubRing {
        shown: cell.grid.focused === cell.wid && !cell.editing
        cornerRadius: 18
    }
}
