pragma Singleton

// The launcher's emoji: Unicode's emoji-test.txt read and parsed once, the first time emoji mode opens, and searched by name on a worker thread.
import QtQuick
import QtQml.WorkerScript
import Quickshell
import Quickshell.Io

// ISLA_EMOJI_TEST is the file's path (modules/home.nix sets it to nixpkgs'
// unicode-emoji). Nothing is read until search() is first called; the
// parsed list then lives in the worker, so a search never blocks the GUI
// thread. `results` answers the latest search only.
Singleton {
    id: root

    readonly property string path: Quickshell.env("ISLA_EMOJI_TEST") || ""
    // { e, n, k }: the emoji, its name, its subgroup's words.
    property var results: []
    property bool ready: false
    property bool missing: false
    readonly property int limit: 400

    property string query: ""
    property int seq: 0
    property bool started: false

    function search(q) {
        query = q;
        if (!started) {
            started = true;
            if (path === "")
                missing = true;
            else
                file.path = path;
        }
        if (ready)
            worker.sendMessage({
                op: "search",
                query: q,
                limit: limit,
                seq: ++seq
            });
    }

    FileView {
        id: file

        printErrors: false
        onLoaded: worker.sendMessage({
            op: "parse",
            text: file.text()
        })
        onLoadFailed: root.missing = true
    }

    WorkerScript {
        id: worker

        // An ES module, never a plain .js: Qt 6.11 runs a plain worker
        // script in the engine's global context, which has no slots for
        // top-level let and const, so `list` landed in the next heap
        // object (a GC'd "done" string) and the worker crashed.
        source: "emoji-worker.mjs"
        onMessage: msg => {
            if (msg.op === "parsed") {
                root.ready = true;
                // The file's text is in the worker now.
                file.path = "";
                root.search(root.query);
            } else if (msg.seq === root.seq) {
                root.results = msg.results;
            }
        }
    }
}
