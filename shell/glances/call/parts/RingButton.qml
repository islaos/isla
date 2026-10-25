// A solid round call button (Decline red, Answer green) that brightens on hover, dips when pressed and may breathe.
import QtQuick
import qs.services.state
import qs.ui
import qs.ui.wave

// The ringing answers: a solid circle with one glyph in `ink`, a step
// toward it on hover and scaled down while pressed. `breathing` (Answer)
// swells it to 1.06 with a halo that grows 8 px and fades, 1.4 s a cycle;
// still under reduced motion. The breath animates the halo's margins,
// border and opacity and the swell's scale directly, on this window's
// frames only (WaveLoop): no script per frame (the press reads the swell
// only while held), no other window woken.
Item {
    id: button

    property real diameter: 40
    property color face
    property color ink
    property string glyph
    property real glyphSize: 19
    property string label
    property bool breathing: false
    readonly property bool swelling: breathing && visible && !Theme.reducedMotion

    signal clicked

    implicitWidth: diameter
    implicitHeight: diameter

    Accessible.role: Accessible.Button
    Accessible.name: label

    Rectangle {
        id: halo

        anchors.fill: swell
        visible: button.breathing
        // Qt clamps a radius to half the smaller side: a circle at any size.
        radius: 1000
        color: "transparent"
        border.width: 0
        border.color: Qt.alpha(button.face, 0.6)
    }

    Item {
        id: swell

        anchors.centerIn: parent
        width: button.diameter
        height: width

        Rectangle {
            id: face

            anchors.fill: parent
            radius: width / 2
            color: mouse.containsMouse ? Theme.mix(button.face, button.ink, 0.12) : button.face
            // Pressed, 0.92 overall whatever the swell.
            scale: mouse.pressed ? 0.92 / swell.scale : 1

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
    }

    // 1.4 s a breath, 700 ms InOutSine each way.
    WaveLoop {
        target: halo
        prop: "anchors.margins"
        keys: [0, -8, 0]
        durations: [700, 700]
        easings: [Easing.InOutSine, Easing.InOutSine]
        rest: 0
        running: button.swelling
    }
    WaveLoop {
        target: halo
        prop: "border.width"
        keys: [0, 8, 0]
        durations: [700, 700]
        easings: [Easing.InOutSine, Easing.InOutSine]
        rest: 0
        running: button.swelling
    }
    WaveLoop {
        target: halo
        prop: "opacity"
        keys: [1, 0, 1]
        durations: [700, 700]
        easings: [Easing.InOutSine, Easing.InOutSine]
        rest: 1
        running: button.swelling
    }
    WaveLoop {
        target: swell
        prop: "scale"
        keys: [1, 1.06, 1]
        durations: [700, 700]
        easings: [Easing.InOutSine, Easing.InOutSine]
        rest: 1
        running: button.swelling
    }

    MouseArea {
        id: mouse

        anchors.fill: parent
        hoverEnabled: true
        cursorShape: Qt.PointingHandCursor
        onClicked: button.clicked()
    }
}
