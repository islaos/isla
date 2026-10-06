// A temporary glance's time left on screen: an 18 px ring that empties clockwise from the top.
import QtQuick
import QtQuick.Shapes
import qs.services.state

// `value` 1 is full, 0 empty. A faint full track under the coloured arc.
// Local until the shared progress ring (qs.glances.parts) is merged.
Item {
    id: ring

    property real value: 1
    property color color: Theme.accent
    // The notification row multiplies both by Theme.notice.
    property real size: 18
    property real stroke: 2.5
    readonly property real arcRadius: (size - stroke) / 2

    implicitWidth: size
    implicitHeight: size

    Shape {
        anchors.fill: parent
        preferredRendererType: Shape.CurveRenderer

        ShapePath {
            fillColor: "transparent"
            strokeColor: Qt.rgba(1, 1, 1, 0.12)
            strokeWidth: ring.stroke

            PathAngleArc {
                centerX: ring.size / 2
                centerY: ring.size / 2
                radiusX: ring.arcRadius
                radiusY: ring.arcRadius
                startAngle: 0
                sweepAngle: 360
            }
        }

        ShapePath {
            fillColor: "transparent"
            strokeColor: ring.value > 0.005 ? ring.color : "transparent"
            strokeWidth: ring.stroke
            capStyle: ShapePath.RoundCap

            PathAngleArc {
                centerX: ring.size / 2
                centerY: ring.size / 2
                radiusX: ring.arcRadius
                radiusY: ring.arcRadius
                startAngle: -90
                sweepAngle: 360 * Math.max(0, Math.min(1, ring.value))
            }
        }
    }
}
