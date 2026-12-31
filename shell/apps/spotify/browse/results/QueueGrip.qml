// The drag grip over the art of a song Isla queued: veils the art in the sheet's color on hover and drags the row to reorder.
import QtQuick
import qs.apps.spotify
import qs.services.state
import qs.ui

// Sits over the 40 px art. Vertical drags report their offset; the list
// moves the row and springs the others to the slots the drop would leave.
Rectangle {
    id: grip

    property bool revealed: false
    readonly property bool dragging: drag.active

    signal moved(real dy)
    signal dropped

    width: 40
    height: 40
    radius: 8
    // The sheet veils the art so the ink glyph reads on any cover; denser
    // in light, where the art under it is darker than the veil.
    color: Qt.alpha(Theme.sheet, Theme.dark ? 0.55 : 0.72)
    opacity: revealed || dragging ? 1 : 0
    Accessible.role: Accessible.Button
    Accessible.name: qsTrId("spotify.queueGrip.dragToReorder")

    Behavior on opacity {
        NumberAnimation {
            duration: 120
            easing.type: Easing.OutCubic
        }
    }

    Glyph {
        anchors.centerIn: parent
        size: 18
        color: Theme.ink
        text: Icons.dragHandle
    }

    HoverHandler {
        cursorShape: grip.dragging ? Qt.ClosedHandCursor : Qt.OpenHandCursor
    }

    DragHandler {
        id: drag

        target: null
        xAxis.enabled: false
        onTranslationChanged: if (active)
            grip.moved(translation.y)
        onActiveChanged: if (!active)
            grip.dropped()
    }
}
