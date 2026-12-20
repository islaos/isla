// Shift Enter flash on a row: an accent veil fading out.
import QtQuick
import qs.ui
import qs.services.state

Rectangle {
    id: flashVeil

    function flash() {
        flashAnim.restart();
    }

    anchors.fill: parent
    radius: 12
    color: Theme.accentTint2
    opacity: 0

    NumberAnimation {
        id: flashAnim

        target: flashVeil
        property: "opacity"
        from: 1
        to: 0
        duration: 900
        easing.type: Easing.OutCubic
    }
}
