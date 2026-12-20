// The disc of a CircleButton: its fill, the accent laid over it when on, the glyph and the toggled dot.
import QtQuick
import qs.services.state
import qs.ui
import qs.ui.motion

// The owner sets `color` (the face) and `glyphColor`; both fade over 140 ms.
Rectangle {
    id: face

    property bool on: false
    property bool toggled: false
    property string glyph
    property real glyphSize
    property real glyphOffset: 0
    property real glyphScale: 1
    property color glyphColor

    radius: width / 2

    Behavior on color {
        ColorAnimation {
            duration: 140
        }
    }

    HoverFill {
        radius: face.radius
        color: Theme.accent
        on: face.on
    }

    Glyph {
        anchors.centerIn: parent
        anchors.horizontalCenterOffset: face.glyphOffset
        size: face.glyphSize
        text: face.glyph
        color: face.glyphColor
        scale: face.glyphScale

        Behavior on color {
            ColorAnimation {
                duration: 140
            }
        }
    }

    // The toggled dot, 3 px over the bottom edge.
    Rectangle {
        anchors.horizontalCenter: parent.horizontalCenter
        y: parent.height - 7
        width: 4
        height: 4
        radius: 2
        color: Theme.accent
        visible: face.toggled
    }
}
