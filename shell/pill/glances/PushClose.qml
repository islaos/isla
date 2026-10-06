// Push up on an open view: dragging it 30 px up closes it back to the same glance.
import QtQuick
import "pill-gesture.js" as G

// SPEC 4.1. Fills an open view under its content (z -1), so its own
// controls keep their presses; a press on empty space that moves up more
// than sideways and ends 30 px higher calls deck.close("push"). `stretch`
// (px, up to -18) is how far the host may lift its content meanwhile.
MouseArea {
    id: push

    required property var deck
    readonly property real stretch: pressed && _dy < 0 && Math.abs(_dy) > Math.abs(_dx) ? Math.max(_dy * 0.25, -18) : 0

    property point _start
    property real _dx: 0
    property real _dy: 0

    z: -1

    onPressed: mouse => {
        _start = mapToItem(null, mouse.x, mouse.y);
        _dx = 0;
        _dy = 0;
    }
    onPositionChanged: mouse => {
        const p = mapToItem(null, mouse.x, mouse.y);
        _dx = p.x - _start.x;
        _dy = p.y - _start.y;
    }
    onReleased: {
        if (_dy < -G.T.pushClose && Math.abs(_dy) > Math.abs(_dx))
            deck.close("push");
        _dy = 0;
    }
    onCanceled: _dy = 0
}
