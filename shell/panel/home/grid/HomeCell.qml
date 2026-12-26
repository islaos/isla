// One widget on the grid: its card, its content, and the click that opens its glance where no control takes it.
import QtQuick
import qs.panel.home
import qs.panel.hub
import qs.services.state
import "../layout/layout.js" as Layout

Item {
    id: cell

    required property string wid
    required property var grid

    readonly property var item: grid.byId[wid] ?? null
    readonly property var def: Widgets.def(wid)
    readonly property var span: item ? Layout.dim(Widgets.specs, item) : null
    readonly property alias content: content.item
    // Placed once, it glides from then on.
    property bool settled: false

    x: item ? item.x * grid.pitchX : x
    y: item ? item.y * grid.pitchY : y
    width: span ? span.w * grid.pitchX - grid.gap : width
    height: span ? span.h * grid.pitchY - grid.gap : height

    Accessible.role: Accessible.Grouping
    Accessible.name: def && item ? qsTr("%1, %2, column %3, row %4").arg(def.label).arg(item.size).arg(item.x + 1).arg(item.y + 1) : ""

    Component.onCompleted: settled = true

    Behavior on x {
        enabled: cell.settled && !Theme.reducedMotion
        GlideAnimation {}
    }
    Behavior on y {
        enabled: cell.settled && !Theme.reducedMotion
        GlideAnimation {}
    }

    Rectangle {
        anchors.fill: parent
        radius: 18
        color: mouse.containsMouse || hover.hovered ? Theme.over(Theme.fillHover, Theme.sheet) : Theme.raised

        Behavior on color {
            ColorAnimation {
                duration: 140
            }
        }
    }

    HoverHandler {
        id: hover
    }

    MouseArea {
        id: mouse

        anchors.fill: parent
        hoverEnabled: true
        cursorShape: Qt.PointingHandCursor
        onClicked: cell.grid.open(cell.wid)
    }

    WidgetContent {
        id: content

        anchors.fill: parent
        def: cell.def
        size: cell.item ? cell.item.size : "S"
        deck: cell.grid.deck
        screenName: cell.grid.screenName
        live: cell.grid.live
        menu: cell.grid.menu
    }

    HubRing {
        shown: cell.grid.focused === cell.wid
        cornerRadius: 18
    }
}
