// A solid round call button (Decline red, Answer green) that brightens on hover, dips when pressed and may breathe.
import QtQuick
import qs.services.state
import qs.ui

// The ringing answers: a solid circle with one glyph in `ink`, a step
// toward it on hover and scaled down while pressed. `breathing` (Answer)
// swells it to 1.06 with a halo that grows 8 px and fades, 1.4 s a cycle;
// still under reduced motion.
Item {
    id: button

    property real diameter: 40
    property color face
    property color ink
    property string glyph
    property real glyphSize: 19
    property string label
    property bool breathing: false
    // 0..1..0 while breathing.
    property real breath: 0

    signal clicked

    implicitWidth: diameter
    implicitHeight: diameter

    Accessible.role: Accessible.Button
    Accessible.name: label

    SequentialAnimation on breath {
        running: button.breathing && button.visible && !Theme.reducedMotion
        loops: Animation.Infinite

        NumberAnimation {
            from: 0
            to: 1
            duration: 700
            easing.type: Easing.InOutSine
        }
        NumberAnimation {
            to: 0
            duration: 700
            easing.type: Easing.InOutSine
        }
    }

    Rectangle {
        anchors.centerIn: face
        width: button.diameter + 16 * button.breath
        height: width
        radius: width / 2
        visible: button.breathing && button.breath > 0.01
        color: "transparent"
        border.width: 8 * button.breath
        border.color: Qt.alpha(button.face, 0.6 * (1 - button.breath))
    }

    Rectangle {
        id: face

        anchors.centerIn: parent
        width: button.diameter
        height: width
        radius: width / 2
        color: mouse.containsMouse ? Theme.mix(button.face, button.ink, 0.12) : button.face
        scale: mouse.pressed ? 0.92 : 1 + 0.06 * button.breath

        Behavior on color {
            ColorAnimation {
                duration: 120
            }
        }

        Glyph {
            anchors.centerIn: parent
            size: button.glyphSize
            color: button.ink
            text: button.glyph
        }
    }

    MouseArea {
        id: mouse

        anchors.fill: parent
        hoverEnabled: true
        cursorShape: Qt.PointingHandCursor
        onClicked: button.clicked()
    }
}
