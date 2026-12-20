// The body of a bubble or an ear in the island's colors: square top with asymmetric shoulders, bottom radius, shadow and the alert ring.
import QtQuick
import QtQuick.Effects
import qs.services.state
import qs.pill.bubbles.parts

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

    BubbleAlert {
        alert: body.alert
        beating: body.beating
        radius: body.clampedRadius
        topRadius: body.topRadius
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
}
