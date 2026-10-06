// The picker's second body: a panel of the island's open body budding under the pill, joined to it by a curved neck.
import QtQuick
import QtQuick.Effects
import QtQuick.Shapes
import qs.services.state
import qs.ui

// The picker's second body: a panel of the island's open body (the sheet)
// hanging under the pill, joined to it by a neck whose sides are concave
// fillets, so the island reads as one shape budding a drop rather than two
// windows. Place it with its top on the pill's bottom edge, as wide as the
// pill. `open` springs it in: the neck opens and the panel drops out of
// the pill, the spring's overshoot stretching the neck a little.
Item {
    id: bud

    property bool open: false
    property real gap: 32
    property real neckWidth: 200
    property real fillet: 16
    property real trayHeight: 232
    property real radius: 28
    property alias tray: tray
    readonly property real progress: spring.value
    readonly property real neckHeight: Math.max(0, gap * progress)
    // The parts that take input, for the window's input mask.
    readonly property Item neckItem: neck
    readonly property Item bodyItem: body

    height: gap + trayHeight
    // Visible from the first frame of opening, so the tray can take the
    // keyboard at once.
    visible: open || progress > 0.01

    Spring {
        id: spring

        target: bud.open ? 1 : 0
        response: bud.open ? 0.46 : 0.32
        dampingFraction: bud.open ? 0.7 : 0.9
        epsilon: 0.002
    }

    RectangularShadow {
        x: body.x
        y: body.y
        width: body.width
        height: body.height
        radius: bud.radius
        blur: 28
        offset.y: 8
        color: Theme.shadow
        opacity: body.opacity
        scale: body.scale
        transformOrigin: Item.Top
    }

    // Two fillets at each end: they flare into the pill's bottom edge and
    // into the panel's top edge, quarter circles cut out of the corners.
    // A neck shorter than both fillets shrinks them, so it pinches open.
    Shape {
        id: neck

        readonly property real r: Math.min(bud.fillet, bud.neckHeight / 2)
        readonly property real w: bud.neckWidth + 2 * r
        readonly property real h: bud.neckHeight
        readonly property real waistLeft: r
        readonly property real waistRight: r + bud.neckWidth

        x: Math.round((bud.width - w) / 2)
        width: w
        height: h
        visible: h > 0.5
        preferredRendererType: Shape.CurveRenderer

        ShapePath {
            fillColor: Theme.sheet
            strokeWidth: -1
            startX: 0
            startY: 0

            PathLine {
                x: neck.w
                y: 0
            }
            PathArc {
                x: neck.waistRight
                y: neck.r
                radiusX: neck.r
                radiusY: neck.r
                direction: PathArc.Counterclockwise
            }
            PathLine {
                x: neck.waistRight
                y: neck.h - neck.r
            }
            PathArc {
                x: neck.w
                y: neck.h
                radiusX: neck.r
                radiusY: neck.r
                direction: PathArc.Counterclockwise
            }
            PathLine {
                x: 0
                y: neck.h
            }
            PathArc {
                x: neck.waistLeft
                y: neck.h - neck.r
                radiusX: neck.r
                radiusY: neck.r
                direction: PathArc.Counterclockwise
            }
            PathLine {
                x: neck.waistLeft
                y: neck.r
            }
            PathArc {
                x: 0
                y: 0
                radiusX: neck.r
                radiusY: neck.r
                direction: PathArc.Counterclockwise
            }
        }
    }

    Rectangle {
        id: body

        y: bud.neckHeight
        width: bud.width
        height: bud.trayHeight
        radius: bud.radius
        color: Theme.sheet
        opacity: Math.min(1, bud.progress * 1.6)
        scale: 0.94 + 0.06 * Math.min(1, bud.progress)
        transformOrigin: Item.Top

        PickerTray {
            id: tray

            anchors.fill: parent
            // Content settles a beat after the shape, like the island's
            // own reveals.
            opacity: Math.max(0, Math.min(1, (bud.progress - 0.45) * 2.2))
        }
    }
}
