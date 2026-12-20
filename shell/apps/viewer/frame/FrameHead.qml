// The Viewer head's slot: 16 from the top, 12 from the sides, 40 tall, revealing as the island grows into the viewer.
import QtQuick
import qs.apps.viewer.head
import qs.ui

Reveal {
    id: slot

    required property var frame
    required property var app

    x: 12
    y: 16
    width: parent.width - 24
    height: 40
    shown: slot.app.shown
    delay: 60
    fromScale: 0.98
    transformOrigin: Item.Top

    ViewerHead {
        anchors.fill: parent
        frame: slot.frame
    }
}
