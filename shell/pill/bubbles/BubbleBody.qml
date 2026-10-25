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
    // An accent ring and glow while `alert`; `beating` pulses them (else
    // they hold at the pulse's low end, or its high end under reduced
    // motion).
    property bool alert: false
    property bool beating: false

    default property alias content: inner.data

    readonly property real clampedRadius: Math.max(0, Math.min(bottomRadius, height / 2, width / 2))
    readonly property color bodyColor: open <= 0 ? Theme.rest : open >= 1 ? Theme.sheet : Theme.mix(Theme.rest, Theme.sheet, open)

    // The alert at pulse level `p` (0 or 1), when no animation drives it.
    function pose(p) {
        glowLow.opacity = 1 - p;
        glowHigh.opacity = p;
        ringHigh.opacity = p;
    }

    readonly property bool reduced: Theme.reducedMotion
    onReducedChanged: if (!beat.running)
        pose(reduced ? 1 : 0)
    Component.onCompleted: pose(reduced ? 1 : 0)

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
    // reduced motion). Both ends are drawn once and never change while it
    // pulses: the pulse animates only opacities, so no geometry, blur or
    // shadow is recomputed per frame and no script runs. The glow
    // crossfades its low and high shadows (cached; at mid pulse within
    // 0.06 alpha of the intermediate shadow at its brightest); the high
    // ring fades in over the low one, exactly 0.6 + 0.4 p inside the low
    // ring's 1.5 px.
    RectangularShadow {
        id: glowLow

        anchors.fill: parent
        visible: body.alert
        radius: body.clampedRadius
        blur: 10
        spread: 1
        offset.y: 2
        color: Qt.alpha(Theme.accent, 0.35)
        cached: true
    }
    RectangularShadow {
        id: glowHigh

        anchors.fill: parent
        visible: body.alert
        radius: body.clampedRadius
        blur: 22
        spread: 6
        offset.y: 3
        color: Qt.alpha(Theme.accent, 0.6)
        cached: true
    }
    // Filled accent shapes under the body: the band outside it is the ring.
    Rectangle {
        anchors.fill: parent
        anchors.margins: -1.5
        visible: body.alert
        color: Qt.alpha(Theme.accent, 0.6)
        topLeftRadius: body.topRadius
        topRightRadius: body.topRadius
        bottomLeftRadius: body.clampedRadius + 1.5
        bottomRightRadius: body.clampedRadius + 1.5
        antialiasing: true
    }
    Rectangle {
        id: ringHigh

        anchors.fill: parent
        anchors.margins: -2
        visible: body.alert
        color: Theme.accent
        topLeftRadius: body.topRadius
        topRightRadius: body.topRadius
        bottomLeftRadius: body.clampedRadius + 2
        bottomRightRadius: body.clampedRadius + 2
        antialiasing: true
    }

    SequentialAnimation {
        id: beat

        running: body.alert && body.beating
        loops: Animation.Infinite
        onStopped: body.pose(body.reduced ? 1 : 0)

        ParallelAnimation {
            PulseFade {
                target: glowLow
                to: 0
            }
            PulseFade {
                target: glowHigh
                to: 1
            }
            PulseFade {
                target: ringHigh
                to: 1
            }
        }
        ParallelAnimation {
            PulseFade {
                target: glowLow
                to: 1
            }
            PulseFade {
                target: glowHigh
                to: 0
            }
            PulseFade {
                target: ringHigh
                to: 0
            }
        }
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

    // Half a pulse: 0.55 s ease-in-out on one layer's opacity.
    component PulseFade: NumberAnimation {
        property: "opacity"
        duration: 550
        easing.type: Easing.InOutSine
    }
}
