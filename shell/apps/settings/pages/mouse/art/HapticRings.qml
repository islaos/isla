pragma ComponentBehavior: Bound

// The haptic pulse round the click line: two rings, the second weaker, none at strength 0.
import QtQuick
import QtQuick.Shapes
import qs.services.state
import "depth.js" as Depth

Item {
    id: rings

    property real phase: 0
    property int haptics: 0

    Repeater {
        model: 2

        delegate: Shape {
            id: ring

            required property int index
            readonly property var now: Depth.ring(rings.phase, index, rings.haptics)

            x: 26
            width: 52
            height: 22
            scale: now[0]
            opacity: now[1]
            visible: opacity > 0.01
            preferredRendererType: Shape.CurveRenderer

            ShapePath {
                strokeColor: Theme.accent
                strokeWidth: 2
                fillColor: "transparent"

                PathAngleArc {
                    centerX: 26
                    centerY: 11
                    radiusX: 26
                    radiusY: 11
                    sweepAngle: 360
                }
            }
        }
    }
}
