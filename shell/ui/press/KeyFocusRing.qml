// Keyboard focus ring for list rows and tiles: a 2 px accent line just outside the surface.
import QtQuick
import qs.services.state

// Drop it inside the focusable surface; it fills the parent and draws
// `offset` px outside it (the mock's kit ring: 2 px accent, offset 1 on rows
// and tiles). `radius` is the surface's own corner radius. Show it only for
// keyboard focus (`shown`), never after a mouse click. It fades in 120 ms
// OutCubic like the shell's focus rings; reduced motion shows it at once.
Item {
    id: ring

    property bool shown: false
    property real radius: 0
    property real offset: 1

    anchors.fill: parent
    anchors.margins: -offset
    opacity: shown ? 1 : 0
    visible: opacity > 0.01

    Behavior on opacity {
        enabled: !Theme.reducedMotion

        NumberAnimation {
            duration: 120
            easing.type: Easing.OutCubic
        }
    }

    Rectangle {
        anchors.fill: parent
        radius: ring.radius + ring.offset
        color: "transparent"
        border.width: 2
        border.color: Theme.accent
        antialiasing: true
    }
}
