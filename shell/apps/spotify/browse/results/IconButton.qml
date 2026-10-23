// Round glyph button of the browser (row chevrons, remove, hero actions): quiet, or the solid play disc.
import QtQuick
import qs.services.state
import qs.ui
import qs.ui.motion

// Quiet: no fill at rest and a dim glyph; the pointer brings a fill and ink.
// Solid: an ink disc with a sheet glyph (one per surface: the play action).
// `active` lights the glyph in the accent (a saved heart); `emphasized`
// draws the glyph in ink at rest (the selected row's chevron).
Item {
    id: button

    property string glyph
    property real diameter: 28
    property real glyphSize: Math.round(diameter * 0.43)
    property bool solid: false
    property bool active: false
    property bool emphasized: false
    property string label
    // The glyph's color at rest (quiet buttons).
    property color restColor: Theme.inkDim

    readonly property bool hovered: mouse.containsMouse

    signal clicked

    implicitWidth: diameter
    implicitHeight: diameter
    Accessible.role: Accessible.Button
    Accessible.name: label

    Rectangle {
        anchors.fill: parent
        radius: width / 2
        // Rest: the hover fill at alpha 0, so its fade keeps the colour
        // (ui/motion/HoverFill).
        color: button.solid ? Theme.ink : button.hovered ? Theme.fillHover : Qt.alpha(Theme.fillHover, 0)
        scale: mouse.pressed ? 0.92 : button.solid && button.hovered ? 1.04 : 1

        Behavior on color {
            ColorAnimation {
                duration: 120
                easing.type: Easing.OutCubic
            }
        }
        Behavior on scale {
            NumberAnimation {
                duration: 160
                easing.type: Easing.OutBack
            }
        }

        Glyph {
            anchors.centerIn: parent
            size: button.glyphSize
            text: button.glyph
            color: button.solid ? Theme.sheet : button.active ? Theme.accent : button.hovered || button.emphasized ? Theme.ink : button.restColor

            Behavior on color {
                ColorAnimation {
                    duration: 120
                }
            }
        }
    }

    MotionArea {
        id: mouse

        anchors.fill: parent
        cursorShape: Qt.PointingHandCursor
        onClicked: button.clicked()
    }
}
