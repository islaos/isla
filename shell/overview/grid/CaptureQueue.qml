// The overview's captures in turn: none until the card's open has settled, then at most `slots` windows capture at once, the workspaces on screen first, the next one starting as one finishes.
import QtQuick

// Each capture is a whole window's buffer for a moment, and its snapshot
// an offscreen pass, so none lands mid-motion: tiles ask (`ask`) as they
// are built, and turns start once `open` (the card's open has settled, or
// its guard ran out). A tile starts when granted (its `grant()`), and
// says when its frame is snapshotted to its own size and the buffer gone
// (`done`). Event driven: nothing runs per frame, and a tile that goes
// away leaves the line.
QtObject {
    id: queue

    // Two at once, as before: one at a time, or turns spaced one or two
    // frames apart, gave more late frames at 1 GHz in the sandbox (10
    // per open against 3.4 while capturing), not fewer.
    property int slots: 2
    // Turns may start (the card's open has settled).
    property bool open: false
    // WindowTiles waiting, the urgent (`front`) ones first, and capturing.
    property var waiting: []
    property var running: []

    onOpenChanged: pump()

    function ask(tile, front) {
        if (waiting.includes(tile) || running.includes(tile))
            return;
        const next = waiting.slice();
        const at = front ? next.findIndex(t => !t.front) : -1;
        next.splice(at < 0 ? next.length : at, 0, tile);
        waiting = next;
        pump();
    }

    function done(tile) {
        waiting = waiting.filter(t => t !== tile);
        running = running.filter(t => t !== tile);
        pump();
    }

    function clear() {
        waiting = [];
        running = [];
    }

    function pump() {
        while (open && running.length < slots && waiting.length > 0) {
            const tile = waiting[0];
            waiting = waiting.slice(1);
            running = running.concat([tile]);
            tile.grant();
        }
    }
}
