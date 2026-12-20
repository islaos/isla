// The rounded box behind a timed lyric line: keyboard focus ring and the accent flash after a seek.
import QtQuick
import qs.ui
import qs.services.state

Rectangle {
    id: box

    property bool focused: false

    // A 600 ms accent tint after a seek from this line.
    function flash() {
        flashAnim.restart();
    }

    radius: 12
    color: "transparent"
    border.width: focused ? 2 : 0
    border.color: Theme.accent

    Rectangle {
        id: flashFill

        anchors.fill: parent
        radius: parent.radius
        color: Theme.accentTint
        opacity: 0
    }

    SequentialAnimation {
        id: flashAnim

        PropertyAction {
            target: flashFill
            property: "opacity"
            value: 1
        }
        PauseAnimation {
            duration: 480
        }
        NumberAnimation {
            target: flashFill
            property: "opacity"
            to: 0
            duration: 120
        }
    }
}
