// The drawn rubber band: an accent-tinted rounded rectangle over the rows, fading in with the drag.
import QtQuick
import qs.services.state

Rectangle {
    id: rect

    required property Item content
    property bool active: false

    parent: content
    z: 100
    radius: Math.min(6, width / 2, height / 2)
    color: Theme.accentTint
    border.width: 1
    border.color: Qt.alpha(Theme.accent, 0.75)
    opacity: active ? 1 : 0
    visible: opacity > 0

    Behavior on opacity {
        NumberAnimation {
            duration: rect.active ? 90 : 220
            easing.type: Easing.OutCubic
        }
    }
}
