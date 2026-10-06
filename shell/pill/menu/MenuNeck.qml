// The quick actions card's concave neck: 40 x 12 of black whose sides curve in, joining the pill to the card.
import QtQuick
import QtQuick.Shapes

// The mock's two radial cut-outs: each side is a half ellipse 6 px deep
// and as tall as the neck, so the waist is 28 px at mid height.
Shape {
    id: neck

    implicitWidth: 40
    implicitHeight: 12
    preferredRendererType: Shape.CurveRenderer

    ShapePath {
        fillColor: "#000000"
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
