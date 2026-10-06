// The island's body: square top, concave shoulders, morphing bottom radius, in the theme's rest or sheet color.
import QtQuick
import QtQuick.Shapes
import qs.services.state

// The body hanging from the top edge of the screen.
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
    // The fillet drawn on each side, at most `shoulder`: a bubble or ear
    // beside the pill shrinks the one facing it to 4 px so two fillets meet.
    property real leftShoulder: shoulder
    property real rightShoulder: shoulder
    // 0 at rest, 1 with a view open: the body's color goes from the
    // theme's `rest` to its `sheet` (the same in most themes).
    property real openness: 0
    readonly property color bodyColor: openness <= 0 ? Theme.rest : openness >= 1 ? Theme.sheet : Theme.mix(Theme.rest, Theme.sheet, openness)

    readonly property real clampedRadius: Math.max(0, Math.min(radius, bodyHeight / 2, bodyWidth / 2))

    width: bodyWidth + 2 * shoulder
    height: bodyHeight

    Rectangle {
        id: body

        x: shape.shoulder
        width: shape.bodyWidth
        height: shape.bodyHeight
        color: shape.bodyColor
        antialiasing: true
        topLeftRadius: 0
        topRightRadius: 0
        bottomLeftRadius: shape.clampedRadius
        bottomRightRadius: shape.clampedRadius
    }

    Shoulder {
        x: shape.shoulder - size
        size: shape.leftShoulder
        tone: shape.bodyColor
    }

    Shoulder {
        x: shape.width - shape.shoulder + size
        size: shape.rightShoulder
        tone: shape.bodyColor
        transform: Scale {
            xScale: -1
        }
    }

    // Fills the corner between the top edge and the body's left side, cut
    // by a quarter circle centered on (0, shoulder). It reaches `overlap`
    // px under the body, so the body's fractional edge (a width mid-spring)
    // never leaves an antialiased seam between the two.
    component Shoulder: Shape {
        id: corner

        property real size
        property color tone
        readonly property real overlap: 1

        width: corner.size + overlap
        height: corner.size
        preferredRendererType: Shape.CurveRenderer

        ShapePath {
            fillColor: corner.tone
            strokeWidth: -1
            startX: 0
            startY: 0

            PathLine {
                x: corner.size + corner.overlap
                y: 0
            }
            PathLine {
                x: corner.size + corner.overlap
                y: corner.size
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
