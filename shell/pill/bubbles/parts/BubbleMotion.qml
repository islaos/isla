// A bubble's moves: the poses it takes (bud, drag, edge), its flight to the slot and its sink or close,
// and the check that parks or removes it once a spring has stopped.
import QtQuick
import "../geometry.js" as Geometry

Item {
    id: moves

    required property var owner

    // Ends the flight, the card's close and the sink (landed() does
    // nothing in other modes): checked when a spring starts or stops, once
    // after the mode changes (springs that never move), and on a sink's
    // frames once it nears the pill (the one end that is not a spring
    // stopping; read only while sinking).
    readonly property bool flying: moves.owner.xs.moving || moves.owner.ys.moving || moves.owner.ss.moving
    readonly property bool resizing: moves.owner.bw.moving || moves.owner.bh.moving
    readonly property bool sunk: moves.owner.sinking && (Math.abs(moves.owner.xs.value - moves.owner.xs.target) < 3 && moves.owner.ss.value < 0.62 || !moves.owner.xs.moving && !moves.owner.ss.moving)
    onFlyingChanged: landed()
    onResizingChanged: landed()
    // Later: the sink's springs start once their targets rebind, and
    // landed() reads `sunk` again then.
    onSunkChanged: if (sunk)
        Qt.callLater(landed)

    // Snaps every pose spring to the current targets.
    function snapAll() {
        const b = owner;
        for (const s of [b.xs, b.ys, b.ss, b.vis, b.ink, b.tether])
            s.snap();
    }

    // Follows the pull (SPEC 4.1: the bud grows from 0 at 0 px).
    function pose() {
        const b = owner;
        const p = Geometry.bud(b.deck.bubbles.pullDx, b.deck.bubbles.pullDy, b.host.cx, b.host.pillB, b.bw.value, b.deck.bubbles.pinAt);
        b.xHold = p.x;
        b.yHold = p.y;
        b.sHold = p.s;
        b.inkHold = p.ink;
        b.tHold = p.tether;
        snapAll();
    }

    // Super+Alt+B, the menu: it buds from the pill's side edge.
    function budFromEdge() {
        const b = owner;
        b.mode = "bud";
        b.xHold = b.innerLeft ? b.host.pillR - b.bw.value - 6 : b.host.pillL + 6;
        b.yHold = 0;
        b.sHold = 0.8;
        b.inkHold = 0;
        b.tHold = 1;
        snapAll();
    }

    // To its slot: the neck thins and snaps on the way.
    function fly() {
        owner.mode = "fly";
        owner.hoverStale = true;
        Qt.callLater(landed);
    }

    // Sinks into the pill (merge) or back into it (a pull let go early).
    function sink(how) {
        owner.mode = how;
        Qt.callLater(landed);
    }

    // A flight, a close or a sink ended: parks it or removes it.
    function landed() {
        if (owner.mode === "fly" && !flying)
            owner.mode = "park";
        else if (owner.mode === "closing" && !resizing)
            owner.mode = "park";
        else if (sunk)
            owner.host.removeBubble(owner);
    }

    function beginDrag() {
        owner.xHold = owner.slotX;
        owner.yHold = 0;
        owner.tHold = 0;
        owner.mode = "drag";
        snapAll();
    }

    // Dragged to (x, y): returns the gap to the pill.
    function dragTo(x, y) {
        const b = owner;
        const g = Geometry.gap(b.host.pillRect, {
            l: x,
            r: x + b.bw.value,
            t: y,
            b: y + 32
        });
        b.xHold = x;
        b.yHold = y;
        b.tHold = Geometry.clamp((14 - g) / 14, 0, 1);
        snapAll();
        return g;
    }

    // Follows the pull while this bubble is the one being pulled out.
    Connections {
        target: moves.owner.deck.bubbles
        enabled: moves.owner.mode === "bud" && moves.owner.deck.bubbles.pullKey === moves.owner.key

        function onPullDyChanged() {
            moves.pose();
        }
        function onPullDxChanged() {
            moves.pose();
        }
    }
}
