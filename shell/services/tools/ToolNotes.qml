pragma Singleton

// The color picker's and text recognition's results on the island: a short temporary glance ("toolnote") on the focused monitor once it is free.
import QtQuick
import Quickshell
import qs.services.island

// show() puts the newest result on the focused island; one shown earlier
// leaves first. A result that comes while that island is busy (a view or
// a menu open) waits for it, up to 8 s, then is dropped: the clipboard
// already holds what it says. The wait's timer runs only while one waits.
Singleton {
    id: root

    property var waiting: null
    property int serial: 0

    // `data` is { kind: "color", hex, rgb, hsl } or { kind: "text", lines,
    // failed }; `spoken` is what the screen reader says.
    function show(data, spoken) {
        serial++;
        waiting = {
            key: "tool:" + serial,
            id: "toolnote",
            kind: "temp",
            data: data,
            dwell: data.kind === "color" ? 5000 : 3000,
            spoken: spoken,
            until: Date.now() + 8000
        };
        flush();
    }

    function flush() {
        const e = waiting;
        if (!e)
            return;
        const deck = Decks.focused();
        if (Date.now() > e.until) {
            waiting = null;
            return;
        }
        if (!deck || !deck.temps.passive || deck.moving)
            return;
        waiting = null;
        for (const d of Decks.all)
            for (const t of d.temps.list)
                if (t.id === "toolnote")
                    d.temps.gone(t.key);
        deck.temps.arrive(e);
    }

    Timer {
        interval: 200
        repeat: true
        running: root.waiting !== null
        onTriggered: root.flush()
    }
}
