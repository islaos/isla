pragma Singleton

// How a recording ended, on the island: a temporary glance ("recordnote") on the focused monitor once it is free, with Show in Files and Copy path for a saved file.
import QtQuick
import Quickshell
import qs.services.island

// show() puts the newest one on the focused island; one shown earlier
// leaves first. One that ends while that island is busy (a view or a menu
// open) waits for it, up to 30 s, then is dropped: the file is in
// ~/Videos/Isla either way. The wait's timer runs only while one waits.
Singleton {
    id: root

    property var waiting: null
    property int serial: 0

    // `data` is { saved: true, file } or { saved: false, error }.
    function show(data) {
        serial++;
        waiting = {
            key: "recordnote:" + serial,
            id: "recordnote",
            kind: "temp",
            data: data,
            dwell: data.saved ? 8000 : 5000,
            spoken: data.early ? qsTrId("recorder.recordNotes.recordingStoppedEarly") : data.saved ? qsTrId("recorder.recordNotes.recordingSaved") : qsTrId("recorder.recordNotes.couldNotRecordTheScreen"),
            until: Date.now() + 30000
        };
        flush();
    }

    function flush() {
        const e = waiting;
        if (!e)
            return;
        if (Date.now() > e.until) {
            waiting = null;
            return;
        }
        const deck = Decks.focused();
        if (!deck || !deck.temps.passive || deck.moving)
            return;
        waiting = null;
        for (const d of Decks.all)
            for (const t of d.temps.list)
                if (t.id === "recordnote")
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
