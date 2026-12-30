// The lyrics cache: one JSON file per Spotify track id with the LRCLIB record or a miss, and the timing offset.
import QtQuick
import Quickshell
import Quickshell.Io

// $XDG_CACHE_HOME/isla/lyrics/<track id>.json holds
// { kind: "hit" | "miss", record, fetchedAt, offsetMs }. Hits never expire;
// misses expire after 24 h (read() still returns them, `fresh` says which).
// In memory only when `memoryOnly` (mock mode: scenes must reach every
// state, and the user's cache stays untouched).
Scope {
    id: cache

    property bool memoryOnly: false
    readonly property string dir: (Quickshell.env("XDG_CACHE_HOME") || Quickshell.env("HOME") + "/.cache") + "/isla/lyrics" // i18n: not text
    readonly property real missTtlMs: 24 * 3600 * 1000

    property var _memory: ({})
    property var _pending: []
    property bool _dirMade: false

    function pathFor(id) {
        return dir + "/" + String(id).replace(/[^A-Za-z0-9_-]/g, "_") + ".json";
    }

    // The entry for a track id, or null; `fresh` is false for an old miss.
    function read(id) {
        let entry = memoryOnly ? _memory[id] || null : null;
        if (!memoryOnly) {
            reader.path = pathFor(id);
            try {
                entry = JSON.parse(reader.text() || "null");
            } catch (e) {
                entry = null;
            }
            reader.path = "";
        }
        if (!entry || (entry.kind !== "hit" && entry.kind !== "miss"))
            return null;
        entry.fresh = entry.kind === "hit" || Date.now() - (entry.fetchedAt || 0) < missTtlMs;
        return entry;
    }

    function write(id, entry) {
        const clean = {
            kind: entry.kind,
            record: entry.record || null,
            fetchedAt: entry.fetchedAt || Date.now(),
            offsetMs: entry.offsetMs || 0
        };
        if (memoryOnly) {
            _memory[id] = clean;
            return;
        }
        _pending.push({
            path: pathFor(id),
            text: JSON.stringify(clean)
        });
        if (_dirMade)
            flush();
        else if (!mkdir.running)
            mkdir.running = true;
    }

    function flush() {
        const jobs = _pending;
        _pending = [];
        for (const job of jobs) {
            writer.path = job.path;
            writer.setText(job.text);
            writer.waitForJob();
        }
        writer.path = "";
    }

    FileView {
        id: reader

        preload: false
        blockAllReads: true
        printErrors: false
    }

    FileView {
        id: writer

        preload: false
        blockWrites: true
        atomicWrites: true
        printErrors: false
    }

    Process {
        id: mkdir

        command: ["mkdir", "-p", cache.dir]
        onExited: {
            cache._dirMade = true;
            cache.flush();
        }
    }
}
