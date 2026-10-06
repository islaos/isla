// The quick actions card's concave neck: 40 x 12 whose sides curve in, from the resting pill's color to the card's sheet.
import QtQuick
import QtQuick.Shapes
import qs.services.state

// The mock's two radial cut-outs: each side is a half ellipse 6 px deep
// and as tall as the neck, so the waist is 28 px at mid height.
Shape {
    id: neck

    implicitWidth: 40
    implicitHeight: 12
    preferredRendererType: Shape.CurveRenderer

    ShapePath {
        fillGradient: LinearGradient {
            y2: neck.height

            GradientStop {
                position: 0
                color: Theme.rest
            }
            GradientStop {
                position: 1
                color: Theme.sheet
            }
        }
        strokeColor: "transparent"
        strokeWidth: 0
        startX: 0
        startY: 0

        PathLine {
            x: neck.width
            y: 0
        }
        PathArc {
            x: neck.width
            y: neck.height
            radiusX: 6
            radiusY: neck.height / 2
            direction: PathArc.Counterclockwise
        }
        PathLine {
            x: 0
            y: neck.height
        }
        PathArc {
            x: 0
            y: 0
            radiusX: 6
            radiusY: neck.height / 2
            direction: PathArc.Counterclockwise
        }
    }
}
