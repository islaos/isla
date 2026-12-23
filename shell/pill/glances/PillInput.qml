// Pointer input on the resting pill: drag pages, drag down detaches, flick up dismisses, long press edits, clicks open.
import QtQuick
import "pill-gesture.js" as G
import qs.pill.glances.gesture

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

    function dragTo(mouse) {
        const down = _down;
        const p = scenePoint(mouse);
        const dx = p.x - down.x;
        const dy = p.y - down.y;
        if (down.axis === "") {
            if (Math.hypot(dx, dy) < G.T.slop)
                return;
            longPress.stop();
            act.grab(down, dx, dy);
        }
        if (down.axis === "x") {
            deck.scrub(G.banded(down.p - dx / G.T.dragDistance, deck.count));
            _samples = _samples.concat([[Date.now(), p.x]]).slice(-6);
        } else if (down.axis === "down")
            act.pull(down, dx, dy);
        else if (down.axis === "up")
            act.lift(down, dy);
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
            act.settleDrag(down, cancelled);
        else if (down.axis === "down" && down.bud)
            deck.bubbles.pullEnd(cancelled);
        else if (down.axis === "up")
            act.endLift(down, dy);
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
            return d.jumpTo("home"); // i18n: not text
        if (mouse.button === Qt.RightButton) {
            d.resolve();
            return d.menu.show(d.currentKey, "pill", "pointer"); // i18n: not text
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

    GestureActions {
        id: act

        pointer: input
    }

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
