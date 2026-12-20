// A concave shoulder filling the corner between a top edge and a body's side.
import QtQuick
import QtQuick.Shapes

// Fills the corner between the top edge and a
// body's side, cut by a quarter circle of radius `size`; placed left of
// the body, or `mirror`ed on its right.
Shape {
    id: corner

    property real size: 9
    property bool mirror: false
    property color tone

    width: size
    height: size
    preferredRendererType: Shape.CurveRenderer
    transform: Scale {
        origin.x: corner.size / 2
        xScale: corner.mirror ? -1 : 1
    }

    ShapePath {
        fillColor: corner.tone
        strokeWidth: -1
        startX: 0
        startY: 0

        PathLine {
            x: corner.size
            y: 0
        }
        PathLine {
            x: corner.size
            y: corner.size
        }
        PathArc {
            x: 0
            y: 0
            radiusX: corner.size
            radiusY: corner.size
            direction: PathArc.Counterclockwise
        }
    }
}
