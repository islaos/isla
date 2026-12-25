pragma ComponentBehavior: Bound

// The island's bubbles and ears beside the pill, drawn on one goo layer with their necks.
import QtQuick
import qs.services.state
import qs.pill.bubbles.parts
import "geometry.js" as Geometry

// Gestures SPEC 2.3, 2.5, 4.3. Mirrors the deck's BubbleState: one Bubble
// per bubbled glance (plus the bud while the pill is pulled down, and the
// ones still sinking back in), one Ear per arrival (plus the ones going
// back). Both hang under the pill in window coordinates; the goo under
// them draws the necks. `maskItems` lists the Items the window's input
// mask must cover (at most 4: bubbles, then ears).
Item {
    id: layer

    required property var deck
    required property var shape

    readonly property Item bubbleHost: stage
    readonly property Item earHost: earStage

    // The pill in window coordinates.
    readonly property real pillL: shape.x + shape.shoulder
    readonly property real pillR: pillL + shape.bodyWidth
    readonly property real pillB: shape.bodyHeight
    readonly property real cx: pillL + shape.bodyWidth / 2
    readonly property var pillRect: ({
            l: pillL,
            r: pillR,
            t: 0,
            b: pillB
        })
    // Bubbles tuck away while the island has a view open, an app, the
    // launcher, edit mode or the pairing card, and park beside the pill's
    // last resting width.
    readonly property bool hidden: deck.openView !== "" || deck.appOpen || deck.bubbles.covered || deck.edit.on
    property real restW: shape.bodyWidth

    property var bubbles: ({})
    property var leaving: []
    property var ears: ({})
    // Every ear item, oldest first: each chains from the one before.
    property var earItems: []
    readonly property var bubbleItems: Object.values(bubbles).concat(leaving)

    // Where the first ear hangs: the first side without a parked bubble
    // (right first), past the right bubble when both are taken.
    readonly property var parkedR: parked("r")
    readonly property var parkedL: parked("l")
    readonly property string earSide: !parkedR || parkedL ? "r" : "l"
    readonly property var earBubble: earSide === "r" ? parkedR : parkedL
    readonly property bool earAtPill: earBubble === null
    readonly property var earAnchor: earBubble ? ({
            l: earBubble.drawX,
            r: earBubble.drawX + earBubble.bw.value,
            t: 0,
            b: 32
        }) : pillRect
    // Beside a pill this wide (Isla Viewer) a second ear would hang off the
    // monitor: only the newest arrival hangs, the others wait in
    // BubbleState.ears and come out as it goes back.
    readonly property bool oneEar: width - pillR < 2 * 232 * Theme.notice
    onOneEarChanged: syncEars()

    // While the pill is pulled down the pointer leaves the pill's rect:
    // the pull zone under it keeps the pointer on this window.
    readonly property var maskItems: (deck.bubbles.pullKey !== "" ? [pullZone] : []).concat(bubbleItems.filter(b => b.touchable || b.mode === "drag"), earItems.filter(e => e.phase !== "out")).slice(0, 4)

    function parked(side) {
        return bubbleItems.find(b => b.side === side && b.vis.value > 0.5 && !b.sinking && b.mode !== "bud") ?? null;
    }

    // A pill side the goo joins: its shoulder shrinks to 4 px so the two
    // fillets meet at the top edge.
    function near(side) {
        return bubbleItems.some(b => b.side === side && b.mode !== "bud" && b.mode !== "drag" && !b.sinking && b.vis.value > 0.9) || earItems.some(e => e.side === side && e.atPill && e.tether.value < 0.5);
    }

    // Also run whenever the item set changes: a destroyed hovered item
    // never reports leaving.
    function updateHover() {
        deck.bubbles.hovered = bubbleItems.some(b => b.hovered) || earItems.some(e => e.hovered);
    }

    function rectOf(key) {
        const b = bubbles[key];
        return b ? {
            x: b.rect.x,
            y: b.rect.y,
            w: b.rect.w,
            h: b.rect.h
        } : null;
    }

    // Monitor-coordinate geometry for frame traces (tools/gestures).
    function trace() {
        const m = deck.monitor;
        return Geometry.trace(bubbleItems, earItems, m ? (m.width / (m.scale || 1) - width) / 2 : 0);
    }

    function syncBubbles() {
        flow.syncBubbles();
    }
    function syncEars() {
        flow.syncEars();
    }
    function removeBubble(it) {
        flow.removeBubble(it);
    }
    function removeEar(it, swallow) {
        flow.removeEar(it, swallow);
    }
    function clickEar(it) {
        flow.clickEar(it);
    }

    onBubbleItemsChanged: updateHover()
    onEarItemsChanged: updateHover()
    onHiddenChanged: {
        if (!hidden)
            restW = Qt.binding(() => shape.bodyWidth);
        else
            restW = restW;
    }
    Component.onCompleted: deck.bubbles.layer = layer

    Connections {
        target: layer.deck.bubbles

        function onListChanged() {
            layer.syncBubbles();
        }
        function onPullKeyChanged() {
            layer.syncBubbles();
        }
        function onEarsChanged() {
            layer.syncEars();
        }
    }

    // The pill's shoulder facing a parked bubble or an ear at its edge.
    Binding {
        target: layer.shape
        property: "rightShoulder"
        value: layer.near("r") ? 4 : 9
    }
    Binding {
        target: layer.shape
        property: "leftShoulder"
        value: layer.near("l") ? 4 : 9
    }

    Item {
        id: pullZone

        x: layer.pillL - 80
        width: layer.pillR - layer.pillL + 160
        height: 240
    }

    Goo {
        width: layer.width
        pill: layer.pillRect
        pillRadius: layer.shape.clampedRadius
        tone: layer.shape.bodyColor
        items: layer.bubbleItems.concat(layer.earItems)
    }

    // Ears under the bubbles, both under the pill.
    Item {
        id: earStage

        anchors.fill: parent
    }

    Item {
        id: stage

        anchors.fill: parent
    }

    LayerFlow {
        id: flow

        owner: layer
        bubbleMaker: bubbleComponent
        earMaker: earComponent
    }

    Component {
        id: bubbleComponent

        Bubble {
            deck: layer.deck
            host: layer
        }
    }

    Component {
        id: earComponent

        Ear {
            deck: layer.deck
            host: layer
        }
    }
}
