// The drag grip over the art of a song Isla queued: darkens the art on hover and drags the row to reorder.
import QtQuick
import qs.apps.spotify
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
    color: Qt.rgba(0, 0, 0, 0.55)
    opacity: revealed || dragging ? 1 : 0
    Accessible.role: Accessible.Button
    Accessible.name: "Drag to reorder"

    Behavior on opacity {
        NumberAnimation {
            duration: 120
            easing.type: Easing.OutCubic
        }
    }

    Glyph {
        anchors.centerIn: parent
        size: 18
        text: Icons.dragHandle
    }

    HoverHandler {
        cursorShape: grip.dragging ? Qt.ClosedHandCursor : Qt.OpenHandCursor
    }

    DragHandler {
        id: drag

        target: null
        xAxis.enabled: false
        onTranslationChanged: if (active) grip.moved(translation.y)
        onActiveChanged: if (!active) grip.dropped()
    }
}
