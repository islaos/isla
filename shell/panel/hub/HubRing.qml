// The hub's keyboard focus ring: a 2 px accent ring just outside the item it is dropped in.
import QtQuick
import qs.services.state

// Fills its parent and draws 3 px outside it; `radius` is the parent's
// own corner radius. Shown only while `shown` (the hub's keyboard focus,
// after a key press).
Rectangle {
    id: ring

    property bool shown: false
    property real cornerRadius: 0

    anchors.fill: parent
    anchors.margins: -3
    radius: cornerRadius + 3
    color: "transparent"
    border.width: 2
    border.color: Theme.accent
    antialiasing: true
    opacity: shown ? 1 : 0
    visible: opacity > 0.01

    Behavior on opacity {
        NumberAnimation {
            duration: Theme.reducedMotion ? 0 : 120
            easing.type: Easing.OutCubic
        }
    }
}
