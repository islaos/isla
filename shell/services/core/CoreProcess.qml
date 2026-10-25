// A helper process over stdio JSON lines (isla-files, isla-calendar): requests, replies to callbacks, events out, restarts.

import QtQuick
import Quickshell
import Quickshell.Io

// One helper process (packages/isla-files or packages/isla-calendar,
// their PROTOCOL.md). `request` sends a command and routes its reply to
// the callback, callback(ok, result or error code, message), and the
// reply's parts, if it comes in parts, to onPart(items); requests
// made before the helper is ready wait in a queue that `markReady`
// flushes, in order. Every event line comes out as `event(message)`.
// Lines are handled one turn of the event loop after they arrive, a few
// milliseconds' worth per turn, so a burst (a big folder's parts) never
// holds the GUI thread for long. When the process exits, callbacks in
// flight get (false, "<name>
// stopped"), `stopped` fires and the process restarts, up to five times
// in a row, after which (or if it never gets ready within 3 s) `failed`
// is set.
Scope {
    id: core

    required property string binary
    // The helper's name in log lines.
    property string name: "isla-files"

    // Starts the process while true (and not failed).
    property bool wanted: false
    property bool available: false
    property bool failed: false
    property int restarts: 0
    property int nextId: 1
    property var pending: ({})
    // Part handlers by request id, until its reply.
    property var parts: ({})
    property var queue: []
    // Set by restartNow until the next process starts: lines still coming
    // from the old one are dropped.
    property bool stale: false
    // Lines read and not yet handled, oldest first.
    property var lines: []

    signal event(var message)
    signal stopped

    function request(cmd, args, callback, onPart) {
        wanted = true;
        const id = nextId++;
        const message = Object.assign({}, args || {}, {
            "id": id,
            "cmd": cmd
        });
        if (callback)
            pending[id] = callback;
        if (onPart)
            parts[id] = onPart;
        if (available)
            proc.write(JSON.stringify(message) + "\n");
        else
            queue.push(message);
        return id;
    }

    // The core answered `ready`: requests go straight out from now on,
    // after the queued ones.
    function markReady() {
        available = true;
        failed = false;
        restarts = 0;
        for (const queued of queue)
            proc.write(JSON.stringify(queued) + "\n");
        queue = [];
    }

    function receive(line) {
        // After restartNow only the new process' start line gets through
        // (a helper says `ready` once, when it starts).
        if (stale && !line.includes("\"ready\""))
            return;
        stale = false;
        lines.push(line);
        handler.start();
    }

    // Handles queued lines for about a millisecond, at least one; `all`
    // empties the queue. A handler that throws costs its own line only:
    // the queue and a stop's cleanup go on.
    function handleQueued(all) {
        const start = Date.now();
        while (lines.length > 0) {
            try {
                handleLine(lines.shift());
            } catch (e) {
                console.warn(core.name + ": a reply's handler failed:", e);
            }
            if (!all && Date.now() - start >= 1)
                break;
        }
        if (lines.length > 0)
            handler.start();
    }

    function handleLine(line) {
        let message;
        try {
            message = JSON.parse(line);
        } catch (e) {
            console.warn(core.name + ": bad line", line);
            return;
        }
        if (message.event !== undefined) {
            event(message);
            return;
        }
        if (message.part !== undefined) {
            const take = parts[message.id];
            if (take)
                take(message.part);
            return;
        }
        delete parts[message.id];
        const callback = pending[message.id];
        if (callback) {
            delete pending[message.id];
            callback(message.ok, message.ok ? message.result : message.error, message.message ?? "");
        } else if (!message.ok) {
            console.warn(core.name + ":", message.error, message.message ?? "");
        }
    }

    function handleStop() {
        // What the process said before it went still counts.
        handleQueued(true);
        available = false;
        // Every request in flight is lost with the process.
        const lost = pending;
        pending = {};
        parts = {};
        for (const id in lost)
            lost[id](false, core.name + " stopped", "");
        stopped();
        if (wanted && !failed) {
            restarts++;
            if (restarts > 5)
                failed = true;
            else
                restart.start();
        }
    }

    // Kills the process and starts a fresh one (a fresh helper state),
    // even after `failed`. Requests from now on wait for the new one's
    // `ready`.
    function restartNow() {
        restarts = 0;
        failed = false;
        available = false;
        stale = true;
        startTimeout.stop();
        if (proc.running) {
            proc.signal(9);
            proc.running = false;
        } else {
            restart.restart();
        }
    }

    Process {
        id: proc

        command: [core.binary]
        running: core.wanted && !core.failed
        stdinEnabled: true

        stdout: SplitParser {
            onRead: line => core.receive(line)
        }
        stderr: SplitParser {
            onRead: line => console.warn(line)
        }

        onRunningChanged: {
            if (proc.running)
                startTimeout.restart();
            else
                core.handleStop();
        }
    }

    Timer {
        id: handler

        interval: 0
        onTriggered: core.handleQueued(false)
    }

    // Never started or never got ready: treat the core as missing.
    Timer {
        id: startTimeout

        interval: 3000
        onTriggered: {
            if (!core.available) {
                console.warn(core.name + " did not start");
                core.failed = true;
            }
        }
    }

    Timer {
        id: restart

        interval: 1000
        onTriggered: {
            proc.running = false;
            proc.running = Qt.binding(() => core.wanted && !core.failed);
        }
    }
}
