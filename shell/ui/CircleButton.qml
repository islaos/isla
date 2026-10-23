// Circular toggle button with an optional progress ring.
import QtQuick
import QtQuick.Shapes
import qs.services.state
import qs.ui.motion

// Circular toggle-style button. `on` fills it with the accent; `level`
// (0..1, or -1 for none) draws a progress ring around the edge.
//
// Refined looks, all off by default: `dim` (a quiet glyph in ink dim that
// lights to ink on hover, fill press when pressed), `faint` (ink faint at
// rest: something unavailable), `toggled` (accent glyph and a 4 px accent
// dot, no fill), `lit` (accent glyph only), `solid` (the ink disc with a
// glyph of the sheet: the one play button; hovered, a 2 px fill hover ring
// shows around it, never a size change). `available: false` fades it to 34% and
// ignores the pointer. With keyboard focus, Enter and Space click it; put a
// FocusRing inside to show that focus.
Item {
    id: button

    property string glyph
    property bool on: false
    property real level: -1
    property real diameter: 40
    property string label
    // Quiet buttons sit on an inset fill already, so they only light up on hover.
    property bool quiet: false
    property bool dim: false
    property bool toggled: false
    property bool faint: false
    property bool lit: false
    property bool solid: false
    property bool available: true
    // Toggles announce a checked state to screen readers.
    property bool checkable: false
    property real glyphSize: Math.round(diameter * 0.43)
    property real glyphOffset: 0
    property real glyphScale: 1
    // Pins the hover look (scenes, a key hint showing the press).
    property bool pinHover: false
    readonly property bool hovered: mouse.containsMouse || pinHover

    signal clicked

    implicitWidth: diameter
    implicitHeight: diameter
    opacity: available ? 1 : 0.34

    Accessible.role: checkable ? Accessible.CheckBox : Accessible.Button
    Accessible.name: label
    Accessible.checkable: checkable
    Accessible.checked: toggled
    Accessible.onPressAction: button.clicked()

    Keys.onReturnPressed: button.clicked()
    Keys.onEnterPressed: button.clicked()
    Keys.onSpacePressed: button.clicked()

    function faceColor() {
        if (solid)
            return Theme.ink;
        // `on` is the accent laid over this face (HoverFill, below), so the
        // face never fades between the opaque accent and a fill.
        if (dim && mouse.pressed)
            return Theme.fillPress;
        if (hovered)
            return Theme.fillHover;
        // The hover fill at alpha 0, not "transparent" (black): the fade
        // to the hover fill then keeps its colour (ui/motion/HoverFill).
        return quiet || dim || toggled || lit ? Qt.alpha(Theme.fillHover, 0) : Theme.fill;
    }

    function glyphColor() {
        if (solid)
            return Theme.sheet;
        if (on)
            return Theme.inkOnAccent;
        if (toggled || lit)
            return Theme.accent;
        if (faint && !hovered)
            return Theme.inkFaint;
        return dim && !hovered ? Theme.inkDim : Theme.ink;
    }

    Rectangle {
        id: face

        anchors.fill: parent
        radius: width / 2
        color: button.faceColor()
        scale: mouse.pressed ? 0.92 : 1

        Behavior on color {
            ColorAnimation {
                duration: 140
            }
        }
        Behavior on scale {
            NumberAnimation {
                duration: 160
                easing.type: Easing.OutBack
            }
        }

        HoverFill {
            radius: parent.radius
            color: Theme.accent
            on: button.on
        }

        Glyph {
            anchors.centerIn: parent
            anchors.horizontalCenterOffset: button.glyphOffset
            size: button.glyphSize
            text: button.glyph
            color: button.glyphColor()
            scale: button.glyphScale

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
            visible: button.toggled
        }
    }

    // The solid disc's hover: colour only, just outside the face.
    Rectangle {
        anchors.fill: parent
        anchors.margins: -2
        radius: width / 2
        color: "transparent"
        border.width: 2
        border.color: Theme.fillHover
        visible: button.solid
        opacity: button.hovered ? 1 : 0

        Behavior on opacity {
            NumberAnimation {
                duration: Theme.reducedMotion ? 0 : 120
                easing.type: Easing.OutCubic
            }
        }
    }

    // The ring chases the level, so a volume step sweeps instead of jumping.
    Spring {
        id: levelSpring

        target: Math.min(1, Math.max(0, button.level))
        response: 0.32
        dampingFraction: 0.86
        epsilon: 0.001
    }

    Shape {
        anchors.fill: parent
        visible: button.level >= 0
        preferredRendererType: Shape.CurveRenderer

        ShapePath {
            fillColor: "transparent"
            strokeColor: Theme.accent
            strokeWidth: 2.5
            capStyle: ShapePath.RoundCap

            PathAngleArc {
                centerX: button.diameter / 2
                centerY: button.diameter / 2
                radiusX: button.diameter / 2 - 1.5
                radiusY: button.diameter / 2 - 1.5
                startAngle: -90
                sweepAngle: 360 * Math.min(1, Math.max(0, levelSpring.value))
            }
        }
    }

    MouseArea {
        id: mouse

        anchors.fill: parent
        enabled: button.available
        hoverEnabled: true
        cursorShape: Qt.PointingHandCursor
        onClicked: button.clicked()
    }
}
