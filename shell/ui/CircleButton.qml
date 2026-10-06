// Circular toggle button with an optional progress ring.
import QtQuick
import QtQuick.Shapes
import qs.services.state

// Circular toggle-style button. `on` fills it with the accent; `level`
// (0..1, or -1 for none) draws a progress ring around the edge.
Item {
    id: button

    property string glyph
    property bool on: false
    property real level: -1
    property real diameter: 40
    property string label
    // Quiet buttons sit on an inset fill already, so they only light up on hover.
    property bool quiet: false
    readonly property bool hovered: mouse.containsMouse

    signal clicked

    implicitWidth: diameter
    implicitHeight: diameter

    Accessible.role: Accessible.Button
    Accessible.name: label

    Rectangle {
        id: face

        anchors.fill: parent
        radius: width / 2
        color: button.on ? Theme.accent : (button.hovered ? Theme.fillHover : (button.quiet ? "transparent" : Theme.fill))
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

        Glyph {
            anchors.centerIn: parent
            size: Math.round(button.diameter * 0.43)
            text: button.glyph
            color: button.on ? Theme.inkOnAccent : Theme.ink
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
        hoverEnabled: true
        cursorShape: Qt.PointingHandCursor
        onClicked: button.clicked()
    }
}
