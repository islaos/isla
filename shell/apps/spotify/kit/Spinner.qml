// A ring spinner (a device transferring, authorizing): a 2 px accent arc turning on a faint ring.
import QtQuick
import QtQuick.Shapes
import qs.services.state

Item {
    id: spinner

    property real size: 18

    implicitWidth: size
    implicitHeight: size

    Shape {
        anchors.fill: parent
        preferredRendererType: Shape.CurveRenderer

        RotationAnimator on rotation {
            from: 0
            to: 360
            duration: 800
            loops: Animation.Infinite
            running: spinner.visible
        }

        ShapePath {
            fillColor: "transparent"
            strokeColor: Theme.fillHover
            strokeWidth: 2

            PathAngleArc {
                centerX: spinner.size / 2
                centerY: spinner.size / 2
                radiusX: spinner.size / 2 - 1
                radiusY: spinner.size / 2 - 1
                startAngle: 0
                sweepAngle: 360
            }
        }

        ShapePath {
            fillColor: "transparent"
            strokeColor: Theme.accent
            strokeWidth: 2

            PathAngleArc {
                centerX: spinner.size / 2
                centerY: spinner.size / 2
                radiusX: spinner.size / 2 - 1
                radiusY: spinner.size / 2 - 1
                startAngle: -135
                sweepAngle: 90
            }
        }
    }
}
