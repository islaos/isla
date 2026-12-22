// The sidebar's selection: one pill under the current item that slides between them (240 ms, out-cubic) instead of each fill fading.
import QtQuick
import qs.services.state

Rectangle {
    // The current item's top inside the list, -1 when none.
    property real selectionY: -1

    y: 5 + selectionY
    width: parent.width
    height: 32
    radius: 8
    color: Theme.selected
    visible: selectionY >= 0

    Behavior on y {
        enabled: !Theme.reducedMotion

        NumberAnimation {
            duration: 240
            easing.type: Easing.OutCubic
        }
    }
}
