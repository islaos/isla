// The body of a bubble or an ear in the island's colors: square top with asymmetric shoulders, bottom radius, shadow and the alert ring.
import QtQuick
import QtQuick.Effects
import QtQuick.Shapes
import qs.services.state

// Fills its parent. The shoulder facing the island is the 4 px fillet, the
// outer one 9 px, so two fillets meet at the top edge (SPEC 4.3). A body
// pulled off the top edge rounds its top corners and loses its shoulders.
// Children go inside, clipped to the body.
Item {
    id: body

    // The island is on the left (a right bubble or ear).
    property bool innerLeft: true
    property real bottomRadius: 16
    property real topRadius: 0
    property real shoulders: 1
    // 0 parked (pill level: the resting pill's color and shadow), 1 open
    // as a card (a view: the sheet and the open island's shadow).
    property real open: 0
    // An accent ring and glow: 0 off, else the pulse level 0 to 1.
    property bool alert: false
    property real pulse: 0

    default property alias content: inner.data

    readonly property real clampedRadius: Math.max(0, Math.min(bottomRadius, height / 2, width / 2))
    readonly property color bodyColor: open <= 0 ? Theme.rest : open >= 1 ? Theme.sheet : Theme.mix(Theme.rest, Theme.sheet, open)

    RectangularShadow {
        anchors.fill: parent
        radius: body.clampedRadius
        blur: 28
        offset.y: 8
        color: Theme.shadow
        opacity: body.open
        visible: body.open > 0.002
    }

    // The resting pill's own shadow (Light sets it off a light wallpaper).
    RectangularShadow {
        anchors.fill: parent
        radius: body.clampedRadius
        blur: 16
        offset.y: 4
        color: Theme.restShadow
        opacity: 1 - body.open
        visible: Theme.restShadow.a > 0.002 && body.open < 0.998
    }

    // The alert's glow and 1.5 to 2 px ring (SPEC 4.3; static under
    // reduced motion).
    RectangularShadow {
        anchors.fill: parent
        visible: body.alert
        radius: body.clampedRadius
        blur: 10 + 12 * body.pulse
        spread: 1 + 5 * body.pulse
        offset.y: 2 + body.pulse
        color: Qt.alpha(Theme.accent, 0.35 + 0.25 * body.pulse)
    }
    Rectangle {
        readonly property real ring: 1.5 + 0.5 * body.pulse

        visible: body.alert
        x: -ring
        y: -ring
        width: body.width + 2 * ring
        height: body.height + 2 * ring
        color: Qt.alpha(Theme.accent, 0.6 + 0.4 * body.pulse)
        topLeftRadius: body.topRadius
        topRightRadius: body.topRadius
        bottomLeftRadius: body.clampedRadius + ring
        bottomRightRadius: body.clampedRadius + ring
        antialiasing: true
    }

    Rectangle {
        id: fill

        anchors.fill: parent
        color: body.bodyColor
        antialiasing: true
        topLeftRadius: body.topRadius
        topRightRadius: body.topRadius
        bottomLeftRadius: body.clampedRadius
        bottomRightRadius: body.clampedRadius
    }

    Fillet {
        x: -size
        size: body.innerLeft ? 4 : 9
        tone: body.bodyColor
        opacity: body.shoulders
        visible: opacity > 0.01
    }
    Fillet {
        x: body.width
        size: body.innerLeft ? 9 : 4
        tone: body.bodyColor
        mirror: true
        opacity: body.shoulders
        visible: opacity > 0.01
    }

    Item {
        id: inner

        anchors.fill: parent
        clip: true
    }

    // A concave shoulder: fills the corner between the top edge and a
    // body's side, cut by a quarter circle of radius `size`; placed left of
    // the body, or `mirror`ed on its right.
    component Fillet: Shape {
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
}
