// A window tile's hairline border and its pointer: a click focuses the window, a drag carries it with the overview's ghost.
import QtQuick
import qs.overview
import qs.services.state

// `tile` is the WindowTile it covers.
Item {
    id: input

    required property var tile

    Rectangle {
        anchors.fill: parent
        color: "transparent"
        border.width: 1
        border.color: Theme.line
    }

    MouseArea {
        anchors.fill: parent
        cursorShape: drag.active ? Qt.ClosedHandCursor : Qt.PointingHandCursor
        drag.target: input.tile.ghost
        onPressed: mouse => input.tile.ghost.take(input.tile, input.tile.toplevel, mouse.x, mouse.y)
        onReleased: input.tile.ghost.drop()
        onCanceled: input.tile.ghost.release()
        onClicked: Overview.focus(input.tile.toplevel)
        drag.onActiveChanged: if (drag.active)
            input.tile.ghost.lift()
    }
}
