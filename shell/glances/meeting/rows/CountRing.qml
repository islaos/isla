// A countdown ring: a track and an arc filled clockwise from the top to `progress`.
import QtQuick
import QtQuick.Shapes
import qs.services.state

Shape {
    id: ring

    property real size: 18
    property real stroke: 2.5
    // 0..1.
    property real progress: 0
    property color color: Theme.accent
    property color track: Qt.alpha(color, 0.22)

    readonly property real r: (size - stroke) / 2

    implicitWidth: size
    implicitHeight: size
    preferredRendererType: Shape.CurveRenderer

    ShapePath {
        strokeColor: ring.track
        strokeWidth: ring.stroke
        fillColor: "transparent"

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
        strokeColor: ring.color
        strokeWidth: ring.stroke
        fillColor: "transparent"
        capStyle: ShapePath.RoundCap

        PathAngleArc {
            centerX: ring.size / 2
            centerY: ring.size / 2
            radiusX: ring.r
            radiusY: ring.r
            startAngle: -90
            sweepAngle: 360 * Math.max(0, Math.min(1, ring.progress))
        }
    }
}
