// Keyboard focus ring for Spotify's controls: a 2 px sheet gap, then a 2 px accent ring.
import QtQuick
import qs.services.state

// Drop it inside the focusable control; it fills the parent and draws
// outside it. `radius` is the control's own corner radius (width / 2 for a
// round button). Shown only while `shown` (usually the control's
// activeFocus while the user moves with the keyboard).
Item {
    id: ring

    property bool shown: false
    property real radius: 0

    anchors.fill: parent
    anchors.margins: -4
    opacity: shown ? 1 : 0
    visible: opacity > 0.01

    Behavior on opacity {
        NumberAnimation {
            duration: 120
            easing.type: Easing.OutCubic
        }
    }

    Rectangle {
        anchors.fill: parent
        radius: ring.radius + 4
        color: "transparent"
        border.width: 2
        border.color: Theme.accent
        antialiasing: true
    }

    Rectangle {
        anchors.fill: parent
        anchors.margins: 2
        radius: ring.radius + 2
        color: "transparent"
        border.width: 2
        border.color: Theme.sheet
        antialiasing: true
    }
}
