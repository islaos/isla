pragma Singleton

// Isla Files client: runs the isla-files core over stdio and shares its state (shelf, places, jobs, picks).

import QtQuick
import Quickshell
import Quickshell.Io
import qs.services.state

// The island's side of isla-files (packages/isla-files, PROTOCOL.md): one
// core process for the whole shell, started with the shell (it owns the
// file manager and file chooser D-Bus names) and restarted if it exits.
// Views call `request` and listen to the signals; the shelf, the places,
// the in-island clipboard and file picks live here so every monitor shares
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

    // File picks (PROTOCOL.md `pick`, or pickLocal): the one on screen or
    // null, and the ones waiting for it to be answered. A pick is the
    // request's fields plus `screen`, the output its Files view opened on;
    // local ones (negative `pick`) carry `callback` and maybe `returnTo`.
    property var pick: null
    property var pickQueue: []
    property int nextLocalPick: -1
    // The folder the last answered pick was in, where picks without a
    // folder of their own start.
    property string lastPickFolder: ""
    // A `show` request ({screen, how, paths}) for the Files view on
    // `screen`, which clears it once applied.
    property var showing: null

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

    // Opens Files on the focused monitor at folders or with items selected
    // (FileManager1): `how` is "folders" (opens paths[0]), "items" (its
    // parent, with the paths that live there selected) or "properties"
    // (items plus the properties of paths[0]). Inside a pick it moves the
    // picker instead.
    function show(how, paths) {
        // ShowFolders([]): just open Files.
        if (!paths || paths.length === 0) {
            if (pick === null)
                IslaState.openFiles();
            return;
        }
        const screen = pick !== null ? pick.screen : IslaState.targetScreen();
        showing = {
            "screen": screen,
            "how": how,
            "paths": paths
        };
        IslaState.openFiles(screen);
    }

    // Files at `path` (IPC openFilesAt): a folder opens there, a file opens
    // its folder with it selected. Takes "~" and file:// URIs.
    function openAt(path) {
        let target = String(path).trim();
        if (target.startsWith("file://"))
            target = decodeURIComponent(target.slice(7));
        if (target === "~" || target.startsWith("~/"))
            target = home + target.slice(1);
        if (target.length > 1 && target.endsWith("/"))
            target = target.replace(/\/+$/, "") || "/";
        if (!target.startsWith("/")) {
            console.warn("isla-files: openFilesAt wants an absolute path:", path);
            IslaState.openFiles();
            return;
        }
        request("stat", {
            "path": target
        }, (ok, result) => {
            if (ok)
                root.show(result.dir ? "folders" : "items", [target]);
            else
                root.show("folders", [root.parentOf(target)]);
        });
    }

    // A pick made inside the shell (WhatsApp's and Slack's saves and folder
    // uploads), shaped like the `pick` event; `callback(paths)` gets the
    // absolute paths or null. `returnTo` ("whatsapp" or "slack") reopens
    // that app on the same monitor once Files closes; `screen` picks the
    // monitor (default: the focused one). Returns the pick's id.
    function pickLocal(spec, callback) {
        const id = nextLocalPick--;
        queuePick(Object.assign({}, spec, {
            "pick": id,
            "callback": callback
        }));
        return id;
    }

    function queuePick(spec) {
        if (pick === null)
            beginPick(spec);
        else
            pickQueue = pickQueue.concat([spec]);
    }

    function beginPick(spec) {
        const screen = IslaState.targetScreen(spec.screen);
        const mode = spec.mode === "save" || spec.mode === "saveFiles" ? spec.mode : "open";
        const filters = Array.isArray(spec.filters) ? spec.filters : [];
        const filter = spec.filter >= 0 && spec.filter < filters.length ? spec.filter : -1;
        pick = Object.assign({}, spec, {
            "screen": screen,
            "mode": mode,
            "title": spec.title || "",
            "acceptLabel": spec.acceptLabel || "",
            "multiple": mode === "open" && spec.multiple === true,
            "directory": mode === "open" && spec.directory === true,
            "filters": filters,
            "filter": filter,
            "name": spec.name || "",
            "files": spec.files || [],
            "folder": pickStartFolder(spec, mode)
        });
        IslaState.openFiles(screen);
    }

    // The request's folder, else the last one picked from, else Downloads
    // for a save, Recent for opening files, home for folders.
    function pickStartFolder(spec, mode) {
        if (spec.folder)
            return spec.folder;
        if (lastPickFolder !== "")
            return lastPickFolder;
        if (mode === "save") {
            const downloads = places.find(p => p.icon === "downloads" && p.path);
            return downloads ? downloads.path : home;
        }
        return mode === "open" && spec.directory !== true ? "recent:" : home;
    }

    // Answers the pick on screen: `paths` (absolute) or null for cancel,
    // the filter in use, and the folder the user was in (remembered for
    // the next pick). Closes Files unless another pick is waiting.
    function answerPick(paths, filterIndex, folder) {
        const done = pick;
        if (done === null)
            return;
        if (paths !== null && folder && folder.startsWith("/"))
            lastPickFolder = folder;
        pick = null;
        if (done.pick < 0) {
            if (done.callback)
                done.callback(paths);
        } else {
            request("pickAnswer", {
                "pick": done.pick,
                "paths": paths,
                "filter": filterIndex === undefined ? done.filter : filterIndex
            });
        }
        afterPick(done);
    }

    // The pick `done` is over: the next waiting one takes the view, else
    // Files closes and a local pick's app comes back, unless something
    // else opened meanwhile (the cancel came from opening it).
    function afterPick(done) {
        if (pickQueue.length > 0) {
            const next = pickQueue[0];
            pickQueue = pickQueue.slice(1);
            Qt.callLater(() => root.beginPick(next));
            return;
        }
        if (IslaState.filesScreen === done.screen)
            IslaState.closeFiles();
        if (!done.returnTo)
            return;
        Qt.callLater(() => {
            if (root.pick !== null || IslaState.launcherOpen || IslaState.filesScreen !== "" || IslaState.spotifyScreen !== "" || IslaState.whatsappScreen !== "" || IslaState.slackScreen !== "")
                return;
            if (done.returnTo === "whatsapp")
                IslaState.openWhatsApp(done.screen);
            else if (done.returnTo === "slack")
                IslaState.openSlack(done.screen);
        });
    }

    // The app gave up on a pick (or the core went away): it goes without
    // an answer.
    function dropPick(id) {
        if (pick !== null && pick.pick === id) {
            const done = pick;
            pick = null;
            afterPick(done);
        } else {
            pickQueue = pickQueue.filter(p => p.pick !== id);
        }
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
        case "show":
            show(message.how, message.paths);
            break;
        case "pick":
            {
                const spec = Object.assign({}, message);
                delete spec.event;
                queuePick(spec);
                break;
            }
        case "pickClosed":
            dropPick(message.pick);
            break;
        }
    }

    // Closing the Files view a pick is on (Esc, a click outside, Super+E,
    // another app opening) cancels the pick.
    Connections {
        target: IslaState

        function onFilesScreenChanged() {
            if (root.pick !== null && IslaState.filesScreen !== root.pick.screen)
                root.answerPick(null);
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
            // The core's picks died with it; local ones carry on.
            root.pickQueue = root.pickQueue.filter(p => p.pick < 0);
            if (root.pick !== null && root.pick.pick >= 0)
                root.dropPick(root.pick.pick);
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
