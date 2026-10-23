// Pointer input on the resting pill: drag pages, drag down detaches, flick up dismisses, long press edits, clicks open.
import QtQuick
import "pill-gesture.js" as G

// SPEC 4.1. Sits under the pages, so a row's own buttons take their
// presses first. A press becomes a drag past 6 px and locks its axis:
// sideways scrubs the deck (110 px per glance, rubber band past the ends)
// and springs on release; down pulls a bubble bud (slice D draws it from
// bubbles.pullKey/pullDx/pullDy); up lifts a temporary glance. Held
// 450 ms without passing the slop it enters edit mode. A click that ends a
// drag is swallowed. Middle click jumps to Home, right click opens the
// quick actions. Coordinates are the window's: the pill resizes under the
// pointer while it drags.
MouseArea {
    id: input

    required property var deck
    // Where the pill content is pushed while a refused pull or an up drag
    // stretches it (px, the pager translates its pages).
    readonly property real stretch: _stretch

    property real _stretch: 0
    property var _down: null
    property var _samples: []

    acceptedButtons: Qt.LeftButton | Qt.RightButton | Qt.MiddleButton
    preventStealing: true

    function scenePoint(mouse) {
        return mapToItem(null, mouse.x, mouse.y);
    }

    function begin(mouse) {
        const p = scenePoint(mouse);
        const d = deck;
        _down = {
            x: p.x,
            y: p.y,
            t: Date.now(),
            p: d.pos.value,
            axis: "",
            key: d.currentKey,
            bud: false
        };
        _samples = [[Date.now(), p.x]];
        d.gesture = true;
        longPress.restart();
    }

    function grab(down, dx, dy) {
        down.axis = G.axisOf(dx, dy);
        longPress.stop();
        deck.menu.hide();
        deck.pos.velocity = 0;
        // Down and up act on the glance the pill is heading to; a wheel
        // scrub that resolve() settles let go of the gesture flag the
        // press still holds.
        if (down.axis === "down" || down.axis === "up") {
            deck.resolve();
            deck.gesture = true;
            down.key = deck.currentKey;
        }
        if (down.axis !== "down")
            return;
        const b = deck.bubbles;
        down.bud = typeof b.canBubble === "function" && b.canBubble(down.key);
        if (!down.bud && typeof b.refuse === "function")
            b.refuse(down.key);
    }

    function dragTo(mouse) {
        const down = _down;
        const p = scenePoint(mouse);
        const dx = p.x - down.x;
        const dy = p.y - down.y;
        if (down.axis === "") {
            if (Math.hypot(dx, dy) < G.T.slop)
                return;
            grab(down, dx, dy);
        }
        if (down.axis === "x") {
            deck.scrub(G.banded(down.p - dx / G.T.dragDistance, deck.count));
            _samples = _samples.concat([[Date.now(), p.x]]).slice(-6);
        } else if (down.axis === "down")
            pull(down, dx, dy);
        else if (down.axis === "up")
            lift(down, dy);
    }

    function pull(down, dx, dy) {
        if (!down.bud) {
            _stretch = Math.min(8, Math.max(0, dy) * 0.15);
            return;
        }
        const b = deck.bubbles;
        b.pullKey = down.key;
        b.pullDx = dx;
        b.pullDy = Math.max(0, dy);
    }

    function lift(down, dy) {
        if (deck.current && deck.current.kind === "temp" && "lift" in deck.temps)
            deck.temps.lift = Math.max(0.6 * dy, -24);
        else
            _stretch = Math.max(dy * 0.15, -6);
    }

    // Release (or cancel): settles whatever the press started.
    function finish(mouse, cancelled) {
        const down = _down;
        _down = null;
        longPress.stop();
        deck.gesture = false;
        _stretch = 0;
        if (!down || down.axis === "hold")
            return;
        if (down.axis === "")
            return cancelled ? undefined : click();
        const dy = cancelled ? 0 : scenePoint(mouse).y - down.y;
        if (down.axis === "x")
            settleDrag(down, cancelled);
        else if (down.axis === "down" && down.bud)
            deck.bubbles.pullEnd(cancelled);
        else if (down.axis === "up")
            endLift(down, dy);
    }

    function settleDrag(down, cancelled) {
        if (cancelled)
            return deck.go(Math.round(down.p));
        const r = G.release(deck.pos.value, down.p, G.velocity(_samples, Date.now()));
        deck.go(r.index, r.velocity);
    }

    function endLift(down, dy) {
        const temp = deck.current && deck.current.kind === "temp" && "lift" in deck.temps;
        if (!temp)
            return;
        if (G.flicked(dy, Date.now() - down.t))
            deck.temps.dismiss(down.key);
        else
            deck.temps.lift = 0;
    }

    // A plain click: closes the menu card if it is out, else opens.
    function click() {
        if (deck.menu.open)
            return deck.menu.hide();
        deck.activate("click");
    }

    function press(mouse) {
        const d = deck;
        // The press that closes an open bubble card does nothing else.
        if (d.bubbles.cardKey !== "") {
            d.bubbles.closeCard();
            mouse.accepted = mouse.button === Qt.LeftButton;
            return;
        }
        if (mouse.button === Qt.MiddleButton)
            return d.jumpTo("home");
        if (mouse.button === Qt.RightButton) {
            d.resolve();
            return d.menu.show(d.currentKey, "pill", "pointer");
        }
        begin(mouse);
    }

    onPressed: mouse => press(mouse)
    onPositionChanged: mouse => {
        if (_down)
            dragTo(mouse);
    }
    onReleased: mouse => finish(mouse, false)
    onCanceled: finish(null, true)

    Timer {
        id: longPress

        interval: G.T.longPress
        onTriggered: {
            const down = input._down;
            if (!down || down.axis !== "")
                return;
            down.axis = "hold";
            input.deck.gesture = false;
            input.deck.edit.enter();
        }
    }
}
