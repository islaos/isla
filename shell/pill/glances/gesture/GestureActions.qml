// What the pill's drag does: grabbing an axis, the pull and lift, and the release.
import QtQuick
import "../pill-gesture.js" as G

QtObject {
    id: actions

    required property var pointer

    function grab(down, dx, dy) {
        down.axis = G.axisOf(dx, dy);
        actions.pointer.deck.menu.hide();
        actions.pointer.deck.pos.velocity = 0;
        // Down and up act on the glance the pill is heading to; a wheel
        // scrub that resolve() settles let go of the gesture flag the
        // press still holds.
        if (down.axis === "down" || down.axis === "up") {
            actions.pointer.deck.resolve();
            actions.pointer.deck.gesture = true;
            down.key = actions.pointer.deck.currentKey;
        }
        if (down.axis !== "down")
            return;
        const b = actions.pointer.deck.bubbles;
        down.bud = typeof b.canBubble === "function" && b.canBubble(down.key);
        if (!down.bud && typeof b.refuse === "function")
            b.refuse(down.key);
    }

    function pull(down, dx, dy) {
        if (!down.bud) {
            actions.pointer._stretch = Math.min(8, Math.max(0, dy) * 0.15);
            return;
        }
        const b = actions.pointer.deck.bubbles;
        b.pullKey = down.key;
        b.pullDx = dx;
        b.pullDy = Math.max(0, dy);
    }

    function lift(down, dy) {
        if (actions.pointer.deck.current && actions.pointer.deck.current.kind === "temp" && "lift" in actions.pointer.deck.temps)
            actions.pointer.deck.temps.lift = Math.max(0.6 * dy, -24);
        else
            actions.pointer._stretch = Math.max(dy * 0.15, -6);
    }

    function settleDrag(down, cancelled) {
        if (cancelled)
            return actions.pointer.deck.go(Math.round(down.p));
        const r = G.release(actions.pointer.deck.pos.value, down.p, G.velocity(actions.pointer._samples, Date.now()));
        actions.pointer.deck.go(r.index, r.velocity);
    }

    function endLift(down, dy) {
        const temp = actions.pointer.deck.current && actions.pointer.deck.current.kind === "temp" && "lift" in actions.pointer.deck.temps;
        if (!temp)
            return;
        if (G.flicked(dy, Date.now() - down.t))
            actions.pointer.deck.temps.dismiss(down.key);
        else
            actions.pointer.deck.temps.lift = 0;
    }
}
