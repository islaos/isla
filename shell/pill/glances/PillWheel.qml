// The wheel on the resting pill: a mouse notch steps one glance, a touchpad stream scrubs and settles.
import QtQuick
import "pill-gesture.js" as G

// SPEC 4.2. A notch (no pixel delta, or an angle of 50 or more outside a
// touchpad phase) steps one glance and locks the wheel for 140 ms. A
// touchpad's pixel stream scrubs like a drag (110 px per glance) and
// settles 150 ms after the last delta on the nearest glance, at most one
// from where it started. The larger axis wins. A MouseArea without
// buttons under the pages: a row's own WheelHandler (VolumeWheel over
// Home's volume glyph) takes the wheel first and keeps it.
MouseArea {
    id: wheel

    required property var deck

    property real _lockUntil: 0
    property var _scrub: null

    acceptedButtons: Qt.NoButton

    function notchOf(w, angle) {
        const pixel = w.pixelDelta.x !== 0 || w.pixelDelta.y !== 0;
        const phased = w.phase !== undefined && w.phase !== Qt.NoScrollPhase;
        return !pixel || (Math.abs(angle) >= G.T.notch && !phased);
    }

    function step(dir) {
        const now = Date.now();
        if (now < _lockUntil)
            return;
        _lockUntil = now + G.T.wheelLock;
        deck.step(dir);
    }

    function scrub(delta) {
        const d = deck;
        if (!_scrub) {
            _scrub = {
                p: d.pos.value,
                acc: 0
            };
            d.gesture = true;
        }
        _scrub.acc += delta;
        d.menu.hide();
        d.scrub(G.banded(_scrub.p + _scrub.acc / G.T.dragDistance, d.count));
        settle.restart();
    }

    // Settles a scrub in progress now, as its timer would: on the nearest
    // glance, at most one from where it started. Deck.resolve calls it
    // before an action reads the glance on screen.
    function resolve() {
        const s = _scrub;
        settle.stop();
        _scrub = null;
        if (!s)
            return;
        deck.gesture = false;
        const base = Math.round(s.p);
        deck.go(Math.max(base - 1, Math.min(base + 1, Math.round(deck.pos.value))));
    }

    Component.onCompleted: deck.wheel = wheel
    onWheel: w => {
        const horizontal = Math.abs(w.angleDelta.x) > Math.abs(w.angleDelta.y);
        const angle = horizontal ? w.angleDelta.x : w.angleDelta.y;
        const pixel = horizontal ? w.pixelDelta.x : w.pixelDelta.y;
        if (angle === 0 && pixel === 0)
            return;
        // Qt's deltas are positive away from the user (up, left): back.
        if (notchOf(w, angle))
            step(angle > 0 ? -1 : 1);
        else
            scrub(-pixel);
    }

    Timer {
        id: settle

        interval: G.T.wheelSettle
        onTriggered: wheel.resolve()
    }
}
