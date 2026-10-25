// A solid round call button (Decline red, Answer green) that brightens on hover, dips when pressed and may breathe.
import QtQuick
import qs.services.state
import qs.ui

// The ringing answers: a solid circle with one glyph in `ink`, a step
// toward it on hover and scaled down while pressed. `breathing` (Answer)
// swells it to 1.06 with a halo that grows 8 px and fades, 1.4 s a cycle;
// still under reduced motion. The breath animates the halo's margins,
// border and opacity and the swell's scale directly, so no script runs
// per frame (the press reads the swell only while held).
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

    SequentialAnimation {
        running: button.swelling
        loops: Animation.Infinite
        onStopped: {
            halo.anchors.margins = 0;
            halo.border.width = 0;
            halo.opacity = 1;
            swell.scale = 1;
        }

        BreathHalf {
            haloItem: halo
            swellItem: swell
            rising: true
        }
        BreathHalf {
            haloItem: halo
            swellItem: swell
            rising: false
        }
    }

    MouseArea {
        id: mouse

        anchors.fill: parent
        hoverEnabled: true
        cursorShape: Qt.PointingHandCursor
        onClicked: button.clicked()
    }

    // Half a breath, 700 ms InOutSine: the halo out 8 px and faded and the
    // button at 1.06 (`rising`), or back.
    component BreathHalf: ParallelAnimation {
        id: half

        required property Item haloItem
        required property Item swellItem
        required property bool rising

        NumberAnimation {
            target: half.haloItem
            property: "anchors.margins"
            from: half.rising ? 0 : -8
            to: half.rising ? -8 : 0
            duration: 700
            easing.type: Easing.InOutSine
        }
        NumberAnimation {
            target: half.haloItem
            property: "border.width"
            from: half.rising ? 0 : 8
            to: half.rising ? 8 : 0
            duration: 700
            easing.type: Easing.InOutSine
        }
        NumberAnimation {
            target: half.haloItem
            property: "opacity"
            from: half.rising ? 1 : 0
            to: half.rising ? 0 : 1
            duration: 700
            easing.type: Easing.InOutSine
        }
        NumberAnimation {
            target: half.swellItem
            property: "scale"
            from: half.rising ? 1 : 1.06
            to: half.rising ? 1.06 : 1
            duration: 700
            easing.type: Easing.InOutSine
        }
    }
}
