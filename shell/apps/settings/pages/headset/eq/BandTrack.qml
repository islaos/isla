// A band's 144 px vertical track and thumb: a press or drag reports the level under the pointer.
import QtQuick
import qs.control.parts
import qs.services.state

// `level` is where the thumb is drawn; `picked` is unrounded dB.
Item {
    id: track

    property real level: 0
    property real from: -6
    property real to: 6
    property bool focused: false
    readonly property bool pressed: drag.pressed

    signal picked(real value)

    width: 24
    height: 144

    Rectangle {
        x: 9
        width: 6
        height: parent.height
        radius: 3
        color: Theme.fillHover
    }

    Rectangle {
        x: 4
        y: (track.to - track.level) / (track.to - track.from || 1) * 128
        width: 16
        height: 16
        radius: 8
        color: Theme.ink
        scale: drag.pressed ? 1.25 : 1

        Behavior on scale {
            enabled: !Theme.reducedMotion

            NumberAnimation {
                duration: 120
                easing.type: Easing.OutCubic
            }
        }
    }

    Ring {
        shown: track.focused
        cornerRadius: 12
    }

    MouseArea {
        id: drag

        function follow() {
            track.picked(track.to - (mouseY - 8) / 128 * (track.to - track.from));
        }

        anchors.fill: parent
        cursorShape: Qt.PointingHandCursor
        preventStealing: true
        onPressed: follow()
        onPositionChanged: if (pressed)
            follow()
    }
}
