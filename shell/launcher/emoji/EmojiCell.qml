pragma ComponentBehavior: Bound

// One emoji of the launcher's emoji grid: a raised cell, the selected one ringed in the accent.
import QtQuick
import qs.services.state
import qs.ui.motion

Rectangle {
    id: cell

    required property string emoji
    required property int index
    property real cellWidth: 68
    property bool current: false

    signal moved
    signal activated

    width: cellWidth - 8
    height: 60
    radius: 16
    color: Theme.raised

    HoverFill {
        radius: 16
        color: Theme.fill
        on: mouse.hot && !mouse.pressed && !cell.current
    }

    Text {
        anchors.centerIn: parent
        text: cell.emoji
        font.pixelSize: 28
        renderType: Theme.textRendering
    }

    Rectangle {
        anchors.fill: parent
        radius: 16
        color: "transparent"
        border.width: 2
        border.color: Theme.accent
        visible: cell.current
    }

    MotionArea {
        id: mouse

        anchors.fill: parent
        cursorShape: Qt.PointingHandCursor
        onMoved: cell.moved()
        onClicked: cell.activated()
    }
}
