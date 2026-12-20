pragma Singleton

// Settings > Games over isla-system: the frame rate limit, exceptions and overlay settings (games.json), the Steam library to add from, and the games running now while the page watches.
import QtQuick
import Quickshell
import qs.services.core

// packages/isla-system/PROTOCOL.md, "Games". The helper owns games.json
// and writes MangoHud's files from it. `set` shows a change at once and
// sends the latest one 300 ms after the last (a Custom limit typed digit
// by digit sends once); the helper's reply is the truth, so a refused
// change puts its settings back and says why (`error`). The running games
// come from `gamesWatch`, on while a holder (the page on screen) holds it:
// the helper scans /proc only then.
Singleton {
    id: root

    readonly property bool available: !IslaSystem.failed
    // The first `gamesSettings` answered.
    property bool loaded: false
    // What Reset puts back (and what the page shows until the helper answers).
    readonly property var defaults: ({
            limit: 0,
            method: "early",
            overlay: {
                shown: true,
                preset: "detailed",
                position: "top-left"
            },
            exceptions: []
        })
    property var settings: defaults
    // The last refused or failed change, as a code and the helper's words.
    property string errorCode: ""
    property string errorMessage: ""

    // "idle", "loading", "ready" or "failed"; the reply: { steam, games, truncated }.
    property string libraryState: "idle"
    property var library: ({
            steam: true,
            games: [],
            truncated: false
        })

    property var running: []

    property var pending: null
    property int holds: 0
    property bool watching: false

    function load() {
        IslaSystem.request("gamesSettings", {}, (ok, result, message) => {
            if (ok) {
                root.loaded = true;
                if (root.pending === null)
                    root.settings = result.settings;
            } else {
                root.fail(result, message);
            }
        });
    }

    function set(next) {
        settings = next;
        pending = next;
        errorCode = "";
        debounce.restart();
    }

    function send() {
        const sent = pending;
        IslaSystem.request("gamesSet", {
            settings: sent
        }, (ok, result, message) => {
            if (root.pending !== sent)
                return;
            root.pending = null;
            if (ok)
                root.settings = result.settings;
            else {
                root.fail(result, message);
                root.load();
            }
        });
    }

    function fail(code, message) {
        errorCode = String(code);
        errorMessage = message ?? "";
    }

    function loadLibrary() {
        libraryState = "loading";
        IslaSystem.request("gamesLibrary", {}, (ok, result) => {
            root.libraryState = ok ? "ready" : "failed";
            if (ok)
                root.library = result;
        });
    }

    function hold() {
        holds += 1;
        sync();
    }

    function release() {
        holds = Math.max(0, holds - 1);
        sync();
    }

    function sync() {
        const want = holds > 0;
        if (want === watching)
            return;
        watching = want;
        if (!want)
            running = [];
        IslaSystem.request("gamesWatch", {
            on: want
        }, null);
    }

    Timer {
        id: debounce

        interval: 300
        onTriggered: root.send()
    }

    Connections {
        target: IslaSystem

        function onEvent(m) {
            if (m.event === "gamesRunning" && root.watching)
                root.running = m.games ?? [];
        }

        // A restarted helper watches nothing: ask again once it is back
        // (CoreProcess queues the request until then).
        function onStopped() {
            if (!root.watching)
                return;
            root.watching = false;
            Qt.callLater(root.sync);
        }
    }
}
