pragma Singleton

import QtQuick
import Quickshell
import Quickshell.Io

// The island's side of isla-files (packages/isla-files, PROTOCOL.md): one
// core process for the whole shell, started on first use and restarted if
// it exits. Views call `request` and listen to the signals; the shelf, the
// places and the in-island clipboard live here so every monitor shares
// them.
Singleton {
    id: root

    // ISLA_FILES_BIN runs a development build instead of the one on PATH.
    readonly property string binary: Quickshell.env("ISLA_FILES_BIN") || "isla-files"

    // The core answered `ready`. False before the first start, while it
    // restarts, and when it cannot run at all (then `failed` is set too and
    // pickers fall back to the desktop's dialog).
    property bool available: false
    property bool failed: false
    property string home: Quickshell.env("HOME")

    property var places: []
    property int trashCount: 0
    property var shelf: []
    // Copy/Cut inside Files: paths and whether a paste moves them.
    property var clip: ({
            "paths": [],
            "cut": false
        })
    // Running and recently finished jobs by id, for the progress strip.
    property var jobs: ({})

    // Bumped (batched) when thumbnails arrive; bindings that show one read
    // it so they re-evaluate.
    property int thumbRevision: 0

    signal ready
    signal dirChanged(string path)
    signal searchResults(int search, var hits, bool done)
    signal jobEvent(var job)
    signal printJob(var job)
    signal scanJob(var job)

    property bool wanted: false
    property int nextId: 1
    property var pending: ({})
    property var queue: []
    property var thumbs: ({})
    property var thumbQueue: ({})
    property int restarts: 0

    // Starts the core if it is not running yet. Cheap to call often.
    function start() {
        wanted = true;
    }

    // Sends `cmd` with `args`; `callback(ok, resultOrError)` runs with the
    // reply. Requests made before the core is ready wait for it.
    function request(cmd, args, callback) {
        start();
        const id = nextId++;
        const message = Object.assign({}, args || {}, {
            "id": id,
            "cmd": cmd
        });
        if (callback)
            pending[id] = callback;
        if (available)
            proc.write(JSON.stringify(message) + "\n");
        else
            queue.push(message);
        return id;
    }

    // The thumbnail to show for `entry` ("" while there is none), asking
    // the core for it the first time. Bind with `Files.thumbRevision` in
    // the expression so it updates when it arrives.
    function thumbFor(entry, size) {
        if (!entry || !(entry.kind === "image" || entry.kind === "video" || entry.kind === "pdf"))
            return "";
        // The core makes no thumbnails of SVG; Qt draws the file itself.
        if (entry.mime === "image/svg+xml")
            return entry.path;
        const key = entry.path + "|" + entry.mtime;
        const known = thumbs[key];
        if (known !== undefined)
            return known;
        if (entry.thumb && size !== "x-large") {
            thumbs[key] = entry.thumb;
            return entry.thumb;
        }
        if (!thumbQueue[entry.path]) {
            thumbQueue[entry.path] = {
                "key": key,
                "size": size || "large"
            };
            thumbBatch.restart();
        }
        return "";
    }

    function fileUrl(path) {
        return "file://" + path.split("/").map(encodeURIComponent).join("/");
    }

    // Home shortened to "~".
    function tilde(path) {
        if (path === home)
            return "~";
        return path.startsWith(home + "/") ? "~" + path.slice(home.length) : path;
    }

    function baseName(path) {
        const i = path.lastIndexOf("/");
        return i < 0 ? path : path.slice(i + 1) || "/";
    }

    function parentOf(path) {
        const i = path.lastIndexOf("/");
        return i <= 0 ? "/" : path.slice(0, i);
    }

    function formatSize(bytes) {
        if (bytes < 1000)
            return bytes + " B";
        const units = ["kB", "MB", "GB", "TB"];
        let value = bytes / 1000;
        let unit = 0;
        while (value >= 1000 && unit < units.length - 1) {
            value /= 1000;
            unit++;
        }
        return (value >= 100 ? Math.round(value) : value.toFixed(1)) + " " + units[unit];
    }

    // "09:14" today, "Yesterday", the weekday this week, "Sep 30" this
    // year, "Sep 30 2024" before.
    function formatDate(seconds) {
        if (!seconds)
            return "";
        const date = new Date(seconds * 1000);
        const now = new Date();
        const startOfToday = new Date(now.getFullYear(), now.getMonth(), now.getDate()).getTime();
        const t = date.getTime();
        if (t >= startOfToday)
            return Qt.formatTime(date, "hh:mm");
        if (t >= startOfToday - 86400000)
            return "Yesterday";
        if (t >= startOfToday - 6 * 86400000)
            return Qt.formatDate(date, "dddd");
        if (date.getFullYear() === now.getFullYear())
            return Qt.formatDate(date, "MMM d");
        return Qt.formatDate(date, "MMM d yyyy");
    }

    function setClip(paths, cut) {
        clip = {
            "paths": paths.slice(),
            "cut": cut
        };
        request("clipboard", {
            "paths": paths,
            "cut": cut
        });
    }

    function refreshPlaces() {
        request("places", {}, (ok, result) => {
            if (ok) {
                root.places = result.places;
                root.trashCount = result.trashCount;
            }
        });
    }

    function refreshShelf() {
        request("shelf", {}, (ok, result) => {
            if (ok)
                root.shelf = result.items;
        });
    }

    function shelfAdd(paths) {
        request("shelfAdd", {
            "paths": paths
        });
    }

    function shelfRemove(paths) {
        request("shelfRemove", {
            "paths": paths
        });
    }

    function shelfClear() {
        request("shelfClear", {});
    }

    function onShelf(path) {
        return shelf.some(item => item.path === path);
    }

    function handleLine(line) {
        let message;
        try {
            message = JSON.parse(line);
        } catch (e) {
            console.warn("isla-files: bad line", line);
            return;
        }
        if (message.event !== undefined) {
            handleEvent(message);
            return;
        }
        const callback = pending[message.id];
        if (callback) {
            delete pending[message.id];
            callback(message.ok, message.ok ? message.result : message.error);
        } else if (!message.ok) {
            console.warn("isla-files:", message.error);
        }
    }

    function handleEvent(message) {
        switch (message.event) {
        case "ready":
            home = message.home;
            available = true;
            failed = false;
            restarts = 0;
            for (const queued of queue)
                proc.write(JSON.stringify(queued) + "\n");
            queue = [];
            refreshPlaces();
            refreshShelf();
            ready();
            break;
        case "dirChanged":
            dirChanged(message.path);
            break;
        case "placesChanged":
            // The new list arrives as a change of `places`.
            refreshPlaces();
            break;
        case "thumb":
            {
                const queued = thumbQueue[message.path];
                const key = queued ? queued.key : message.path;
                delete thumbQueue[message.path];
                thumbs[key] = message.thumb;
                thumbBump.restart();
                break;
            }
        case "searchResults":
            searchResults(message.search, message.hits, message.done);
            break;
        case "job":
            {
                const next = Object.assign({}, jobs);
                next[message.job] = message;
                jobs = next;
                if (message.state === "done" || message.state === "failed" || message.state === "cancelled")
                    jobSweep.restart();
                jobEvent(message);
                break;
            }
        case "shelfChanged":
            shelf = message.items;
            break;
        case "printJob":
            printJob(message);
            break;
        case "scanJob":
            scanJob(message);
            break;
        }
    }

    Process {
        id: proc

        command: [root.binary]
        running: root.wanted && !root.failed
        stdinEnabled: true

        stdout: SplitParser {
            onRead: line => root.handleLine(line)
        }
        stderr: SplitParser {
            onRead: line => console.warn(line)
        }

        onRunningChanged: {
            if (running) {
                startTimeout.restart();
                return;
            }
            root.available = false;
            // Every request in flight is lost with the process.
            const lost = root.pending;
            root.pending = {};
            for (const id in lost)
                lost[id](false, "isla-files stopped");
            root.thumbQueue = {};
            if (root.wanted && !root.failed) {
                root.restarts++;
                if (root.restarts > 5)
                    root.failed = true;
                else
                    restart.start();
            }
        }
    }

    // Never started or never got ready: treat the core as missing.
    Timer {
        id: startTimeout

        interval: 3000
        onTriggered: {
            if (!root.available) {
                console.warn("isla-files did not start; pickers use the desktop dialog");
                root.failed = true;
            }
        }
    }

    Timer {
        id: restart

        interval: 1000
        onTriggered: {
            proc.running = false;
            proc.running = Qt.binding(() => root.wanted && !root.failed);
        }
    }

    Timer {
        id: thumbBatch

        interval: 30
        onTriggered: {
            const bySize = {};
            for (const path in root.thumbQueue) {
                const queued = root.thumbQueue[path];
                if (queued.sent)
                    continue;
                queued.sent = true;
                (bySize[queued.size] = bySize[queued.size] || []).push(path);
            }
            for (const size in bySize)
                root.request("thumbs", {
                    "paths": bySize[size],
                    "size": size
                });
        }
    }

    Timer {
        id: thumbBump

        interval: 50
        onTriggered: root.thumbRevision++
    }

    // Finished jobs stay on the strip for a moment, then go.
    Timer {
        id: jobSweep

        interval: 2500
        onTriggered: {
            const next = {};
            for (const id in root.jobs) {
                const job = root.jobs[id];
                if (job.state === "running" || job.state === "conflict")
                    next[id] = job;
            }
            root.jobs = next;
        }
    }
}
