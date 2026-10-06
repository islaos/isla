// A progress ring filling clockwise from the top: the timer, countdowns.
import QtQuick
import QtQuick.Shapes
import qs.services.state

Item {
    id: ring

    property real size: 18
    property real stroke: 2.5
    // 0..1.
    property real fraction: 0
    property color color: Theme.accent
    property color trackColor: Theme.fillHover

    readonly property real r: (size - stroke) / 2

    implicitWidth: size
    implicitHeight: size

    Shape {
        anchors.fill: parent
        preferredRendererType: Shape.CurveRenderer

        ShapePath {
            fillColor: "transparent"
            strokeColor: ring.trackColor
            strokeWidth: ring.stroke

            PathAngleArc {
                centerX: ring.size / 2
                centerY: ring.size / 2
                radiusX: ring.r
                radiusY: ring.r
                startAngle: 0
                sweepAngle: 360
            }
        }

        ShapePath {
            fillColor: "transparent"
            strokeColor: ring.fraction > 0.001 ? ring.color : "transparent"
            strokeWidth: ring.stroke
            capStyle: ShapePath.RoundCap

            PathAngleArc {
                centerX: ring.size / 2
                centerY: ring.size / 2
                radiusX: ring.r
                radiusY: ring.r
                startAngle: -90
                sweepAngle: 360 * Math.max(0, Math.min(1, ring.fraction))
            }
        }
    }
}
