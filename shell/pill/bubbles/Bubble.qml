pragma ComponentBehavior: Bound

// One bubble beside the pill: its springs, its pose (bud, flight, parked, card, merge), and its mini or grown card.
import QtQuick
import qs.glances
import qs.services.state
import qs.ui
import qs.pill.bubbles.parts
import "geometry.js" as Geometry

// SPEC 2.3, 2.3.1, 4.3. Window coordinates come from the host (the pill's
// centre, edges and resting width). `mode`: "bud" (pulled out of the pill,
// or about to bud from its edge), "fly" (to its slot), "park", "drag",
// "card" (grown into its card), "closing", "merge" or "retract" (sinking
// into the pill; the host destroys it once gone). The inner edge sits 8 px
// from the pill and never moves while the card grows or shrinks.
Item {
    id: bubble

    required property var deck
    required property var host
    required property string key
    required property string entryId
    required property string side

    property string mode: "bud"
    readonly property var def: Glances.def(entryId)
    readonly property bool cardOn: deck.bubbles.cardKey === key
    readonly property bool innerLeft: side === "r"
    readonly property bool parkLike: mode === "park" || mode === "card" || mode === "closing"
    readonly property bool sinking: mode === "merge" || mode === "retract"
    readonly property bool touchable: vis.value > 0.5 && !sinking && mode !== "bud"
    readonly property bool shown: !sinking && mode !== "bud" && vis.value > 0.5
    readonly property var entry: deck.bubbles.find(key)

    // The mini's width plus its 0 10 padding, and the card's size.
    readonly property real miniW: Math.max(32, Math.ceil(content.miniWidth) + 20)
    readonly property real slotX: innerLeft ? host.cx + host.restW / 2 + 8 : host.cx - host.restW / 2 - 8 - bw.value

    readonly property BubbleSprings springs: BubbleSprings {
        owner: bubble
    }
    readonly property BubbleMotion moves: BubbleMotion {
        owner: bubble
    }
    readonly property Spring xs: springs.xs
    readonly property Spring ys: springs.ys
    readonly property Spring ss: springs.ss
    readonly property Spring vis: springs.vis
    readonly property Spring ink: springs.ink
    readonly property Spring tether: springs.tether
    readonly property Spring bw: springs.bw
    readonly property Spring bh: springs.bh
    readonly property Spring br: springs.br
    readonly property var cardItem: content.card

    // Manual poses (bud, drag), applied with snap().
    property real xHold: 0
    property real yHold: 0
    property real sHold: 1
    property real inkHold: 1
    property real tHold: 0

    // The drawn pose: hidden bubbles tuck towards the pill's centre.
    readonly property real v01: Geometry.clamp(vis.value, 0, 1)
    readonly property real drawX: Geometry.lerp(host.cx - bw.value / 2, parkLike ? slotX : xs.value, v01)
    readonly property real drawY: Math.max(0, ys.value)
    readonly property real sc: Math.max(0.05, ss.value * Geometry.lerp(0.6, 1, v01))
    // The visible (scaled) rect, scaled from the top centre.
    readonly property var rect: ({
            x: drawX + bw.value * (1 - sc) / 2,
            y: drawY,
            w: bw.value * sc,
            h: bh.value * sc
        })
    readonly property real neckWidth: v01 > 0.5 ? 18 * Geometry.clamp(tether.value, 0, 1) : 0

    x: drawX
    y: drawY
    width: bw.value
    height: bh.value
    scale: sc
    transformOrigin: Item.Top
    opacity: Geometry.clamp(v01 * 1.5, 0, 1)
    visible: opacity > 0.001
    enabled: touchable

    // The goo host's copy (Goo.qml): the rect reaches above the screen's
    // top while it hangs there, and the neck to the pill.
    readonly property var gooRect: ({
            on: v01 >= 0.3,
            x: rect.x,
            y: drawY <= 1 ? -40 : drawY,
            w: rect.w,
            h: Math.min(drawY + rect.h - (drawY <= 1 ? -40 : drawY), 160),
            r: Math.min(br.value * sc, rect.w / 2)
        })
    readonly property string gooNeck: Geometry.path(host.pillRect, {
        l: rect.x,
        r: rect.x + rect.w,
        t: drawY,
        b: drawY + Math.min(rect.h, 32)
    }, neckWidth, 0, 48)

    onCardOnChanged: {
        if (cardOn) {
            mode = "card";
            content.checkFit();
        } else if (mode === "card") {
            mode = Theme.reducedMotion ? "park" : "closing";
            Qt.callLater(moves.landed);
        }
    }

    BubbleBody {
        anchors.fill: parent
        innerLeft: bubble.innerLeft
        bottomRadius: bubble.br.value
        topRadius: Geometry.clamp(bubble.drawY * 1.6, 0, 16)
        shoulders: Geometry.clamp(1 - bubble.drawY / 3, 0, 1)
        // Parked mini to card: the pill's color to the sheet's, the same
        // ramp as the card's height.
        open: Geometry.clamp((bubble.bh.value - 32) / 40, 0, 1)
        alert: alarm.on
        beating: alarm.beating

        BubbleInput {
            id: input

            anchors.fill: parent
            bubble: bubble
        }

        BubbleContent {
            id: content

            anchors.fill: parent
            bubble: bubble
        }
    }

    BubbleAlarm {
        id: alarm
        def: bubble.def
        calming: bubble.entryId === "timer"
        opened: bubble.cardOn
        seen: bubble.visible
    }

    // A bubble that flies away from under a still pointer gets no leave
    // event (the pointer is outside the input mask): its hover counts
    // again only once the pointer moves over it.
    property bool hoverStale: false
    readonly property bool hovered: hover.hovered && touchable && !hoverStale
    onHoveredChanged: host.updateHover()
    HoverHandler {
        id: hover

        onHoveredChanged: bubble.hoverStale = false
        onPointChanged: bubble.hoverStale = false
    }

    activeFocusOnTab: true
    Accessible.role: Accessible.Button
    Accessible.name: bubble.def ? (bubble.cardOn ? qsTrId("pill.bubble.openInBubble") : qsTrId("pill.bubble.bubble")).arg(bubble.def.label) : ""
    Keys.onPressed: event => input.keyPressed(event)
}
