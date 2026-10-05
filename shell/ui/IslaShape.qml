// The island's black body: square top, concave shoulders, morphing bottom radius.
import QtQuick
import QtQuick.Shapes
import qs.services.state

// The black body hanging from the top edge of the screen.
//
// Square top corners meet the bezel; two concave fillets ("shoulders") flare
// into the edge so the island reads as part of the frame rather than a
// sticker on top of it. The bottom corners carry the morphing radius.
Item {
    id: shape

    property real bodyWidth: 200
    property real bodyHeight: 32
    property real radius: 16
    property real shoulder: 9

    readonly property real clampedRadius: Math.max(0, Math.min(radius, bodyHeight / 2, bodyWidth / 2))

    width: bodyWidth + 2 * shoulder
    height: bodyHeight

    Rectangle {
        id: body

        x: shape.shoulder
        width: shape.bodyWidth
        height: shape.bodyHeight
        color: Theme.pill
        antialiasing: true
        topLeftRadius: 0
        topRightRadius: 0
        bottomLeftRadius: shape.clampedRadius
        bottomRightRadius: shape.clampedRadius
    }

    Shoulder {
        x: 0
        size: shape.shoulder
    }

    Shoulder {
        x: shape.width
        size: shape.shoulder
        transform: Scale {
            xScale: -1
        }
    }

    // Fills the corner between the top edge and the body's left side, cut
    // by a quarter circle centered on (0, shoulder).
    component Shoulder: Shape {
        id: corner

        property real size

        width: corner.size
        height: corner.size
        preferredRendererType: Shape.CurveRenderer

        ShapePath {
            fillColor: Theme.pill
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
}
