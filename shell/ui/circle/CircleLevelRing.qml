// The progress ring around a CircleButton: an accent arc that chases `level` (0..1), hidden below 0.
import QtQuick
import QtQuick.Shapes
import qs.services.state
import qs.ui

Shape {
    id: ring

    property real level: -1
    property real diameter: 40

    visible: level >= 0
    preferredRendererType: Shape.CurveRenderer

    // The ring chases the level, so a volume step sweeps instead of jumping.
    Spring {
        id: levelSpring

        target: Math.min(1, Math.max(0, ring.level))
        response: 0.32
        dampingFraction: 0.86
        epsilon: 0.001
    }

    ShapePath {
        fillColor: "transparent"
        strokeColor: Theme.accent
        strokeWidth: 2.5
        capStyle: ShapePath.RoundCap

        PathAngleArc {
            centerX: ring.diameter / 2
            centerY: ring.diameter / 2
            radiusX: ring.diameter / 2 - 1.5
            radiusY: ring.diameter / 2 - 1.5
            startAngle: -90
            sweepAngle: 360 * Math.min(1, Math.max(0, levelSpring.value))
        }
    }
}
