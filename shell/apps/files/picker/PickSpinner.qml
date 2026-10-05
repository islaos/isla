// A turning arc for work the core reports later (printers, scans).
import QtQuick
import QtQuick.Shapes
import qs.services.state

// A turning arc for work the core reports later (printers, scans).
Item {
    id: spinner

    property real size: 18
    property color color: Theme.inkDim

    implicitWidth: size
    implicitHeight: size

    Shape {
        anchors.fill: parent
        preferredRendererType: Shape.CurveRenderer

        ShapePath {
            fillColor: "transparent"
            strokeColor: spinner.color
            strokeWidth: Math.max(1.5, spinner.size / 9)
            capStyle: ShapePath.RoundCap

            PathAngleArc {
                centerX: spinner.size / 2
                centerY: spinner.size / 2
                radiusX: spinner.size / 2 - 1.5
                radiusY: spinner.size / 2 - 1.5
                startAngle: 0
                sweepAngle: 270
            }
        }

        RotationAnimator on rotation {
            from: 0
            to: 360
            duration: 900
            loops: Animation.Infinite
            running: spinner.visible
        }
    }
}
