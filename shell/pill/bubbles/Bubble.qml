pragma ComponentBehavior: Bound

// One bubble beside the pill: its springs, its pose (bud, flight, parked, card, merge), and its mini or grown card.
import QtQuick
import qs.glances
import qs.services.state
import qs.ui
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

    // Manual poses (bud, drag), applied with snap().
    property real xHold: 0
    property real yHold: 0
    property real sHold: 1
    property real inkHold: 1
    property real tHold: 0

    readonly property Spring xs: Spring {
        target: bubble.mode === "fly" ? bubble.slotX : bubble.sinking ? bubble.host.cx - bubble.bw.value / 2 : bubble.xHold
        response: 0.42
        dampingFraction: 0.66
        epsilon: 0.05
    }
    readonly property Spring ys: Spring {
        target: bubble.mode === "bud" || bubble.mode === "drag" ? bubble.yHold : 0
        response: 0.4
        dampingFraction: 0.78
        epsilon: 0.05
    }
    readonly property Spring ss: Spring {
        target: bubble.mode === "bud" ? bubble.sHold : bubble.mode === "drag" ? 1.04 : bubble.mode === "merge" ? 0.55 : bubble.mode === "retract" ? 0.6 : 1
        response: 0.34
        dampingFraction: 0.68
        epsilon: 0.002
    }
    readonly property Spring vis: Spring {
        target: bubble.mode === "bud" || bubble.mode === "drag" || !bubble.host.hidden ? 1 : 0
        response: 0.26
        dampingFraction: 0.92
        epsilon: 0.002
    }
    readonly property Spring ink: Spring {
        target: bubble.mode === "bud" ? bubble.inkHold : bubble.sinking ? 0 : 1
        response: 0.3
        dampingFraction: 0.9
        epsilon: 0.002
    }
    readonly property Spring tether: Spring {
        target: bubble.mode === "bud" || bubble.mode === "drag" ? bubble.tHold : bubble.sinking ? 1 : 0
        response: 0.5
        dampingFraction: 1
        epsilon: 0.002
    }
    // Its own size: grows into the card with the island's growing pairs,
    // back with the shrinking ones.
    readonly property Spring bw: Spring {
        target: bubble.cardOn && content.card ? content.card.implicitWidth : bubble.miniW
        response: bubble.cardOn ? 0.44 : 0.38
        dampingFraction: bubble.cardOn ? 0.74 : 0.86
        epsilon: 0.05
    }
    readonly property Spring bh: Spring {
        target: bubble.cardOn && content.card ? content.card.implicitHeight : 32
        response: bubble.cardOn ? 0.5 : 0.4
        dampingFraction: bubble.cardOn ? 0.72 : 0.88
        epsilon: 0.05
    }
    readonly property Spring br: Spring {
        target: bubble.cardOn && content.card ? content.card.radius : 16
        response: 0.42
        dampingFraction: 0.9
        epsilon: 0.05
    }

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

    // Snaps every pose spring to the current targets.
    function snapAll() {
        for (const s of [xs, ys, ss, vis, ink, tether])
            s.snap();
    }

    // Follows the pull (SPEC 4.1: the bud grows from 0 at 0 px).
    function pose() {
        const p = Geometry.bud(deck.bubbles.pullDx, deck.bubbles.pullDy, host.cx, host.pillB, bw.value, deck.bubbles.pinAt);
        xHold = p.x;
        yHold = p.y;
        sHold = p.s;
        inkHold = p.ink;
        tHold = p.tether;
        snapAll();
    }

    // Super+Alt+B, the menu: it buds from the pill's side edge.
    function budFromEdge() {
        mode = "bud";
        xHold = innerLeft ? host.pillR - bw.value - 6 : host.pillL + 6;
        yHold = 0;
        sHold = 0.8;
        inkHold = 0;
        tHold = 1;
        snapAll();
    }

    // To its slot: the neck thins and snaps on the way.
    function fly() {
        mode = "fly";
        hoverStale = true;
        Qt.callLater(landed);
    }

    // Sinks into the pill (merge) or back into it (a pull let go early).
    function sink(how) {
        mode = how;
        Qt.callLater(landed);
    }

    // A flight, a close or a sink ended: parks it or removes it.
    function landed() {
        if (mode === "fly" && !flying)
            mode = "park";
        else if (mode === "closing" && !resizing)
            mode = "park";
        else if (sunk)
            host.removeBubble(bubble);
    }

    function beginDrag() {
        xHold = slotX;
        yHold = 0;
        tHold = 0;
        mode = "drag";
        snapAll();
    }

    // Dragged to (x, y): returns the gap to the pill.
    function dragTo(x, y) {
        const g = Geometry.gap(host.pillRect, {
            l: x,
            r: x + bw.value,
            t: y,
            b: y + 32
        });
        xHold = x;
        yHold = y;
        tHold = Geometry.clamp((14 - g) / 14, 0, 1);
        snapAll();
        return g;
    }

    onCardOnChanged: {
        if (cardOn) {
            mode = "card";
            content.checkFit();
        } else if (mode === "card") {
            mode = Theme.reducedMotion ? "park" : "closing";
            Qt.callLater(bubble.landed);
        }
    }

    Connections {
        target: bubble.deck.bubbles
        enabled: bubble.mode === "bud" && bubble.deck.bubbles.pullKey === bubble.key

        function onPullDyChanged() {
            bubble.pose();
        }
        function onPullDxChanged() {
            bubble.pose();
        }
    }

    // Ends the flight, the card's close and the sink (landed() does
    // nothing in other modes): checked when a spring starts or stops, once
    // after the mode changes (springs that never move), and on a sink's
    // frames once it nears the pill (the one end that is not a spring
    // stopping; read only while sinking).
    readonly property bool flying: xs.moving || ys.moving || ss.moving
    readonly property bool resizing: bw.moving || bh.moving
    readonly property bool sunk: sinking && (Math.abs(xs.value - xs.target) < 3 && ss.value < 0.62 || !xs.moving && !ss.moving)
    onFlyingChanged: landed()
    onResizingChanged: landed()
    // Later: the sink's springs start once their targets rebind, and
    // landed() reads `sunk` again then.
    onSunkChanged: if (sunk)
        Qt.callLater(landed)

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
    Accessible.name: bubble.def ? (bubble.cardOn ? bubble.def.label + ", open in bubble" : bubble.def.label + ", bubble") : ""
    Keys.onPressed: event => input.keyPressed(event)
}
