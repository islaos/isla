// The isla-files core process: stdio JSON requests, replies to callbacks, events out, restarts.

import QtQuick
import Quickshell
import Quickshell.Io

// One isla-files process (packages/isla-files, PROTOCOL.md). `request`
// sends a command and routes its reply to the callback; requests made
// before the core is ready wait in a queue that `markReady` flushes, in
// order. Every event line comes out as `event(message)`. When the process
// exits, callbacks in flight get (false, "isla-files stopped"), `stopped`
// fires and the process restarts, up to five times in a row, after which
// (or if it never gets ready within 3 s) `failed` is set.
Scope {
    id: core

    required property string binary

    // Starts the process while true (and not failed).
    property bool wanted: false
    property bool available: false
    property bool failed: false
    property int restarts: 0
    property int nextId: 1
    property var pending: ({})
    property var queue: []

    signal event(var message)
    signal stopped

    function request(cmd, args, callback) {
        wanted = true;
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

    function handleLine(line) {
        let message;
        try {
            message = JSON.parse(line);
        } catch (e) {
            console.warn("isla-files: bad line", line);
            return;
        }
        if (message.event !== undefined) {
            event(message);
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

    function handleStop() {
        available = false;
        // Every request in flight is lost with the process.
        const lost = pending;
        pending = {};
        for (const id in lost)
            lost[id](false, "isla-files stopped");
        stopped();
        if (wanted && !failed) {
            restarts++;
            if (restarts > 5)
                failed = true;
            else
                restart.start();
        }
    }

    Process {
        id: proc

        command: [core.binary]
        running: core.wanted && !core.failed
        stdinEnabled: true

        stdout: SplitParser {
            onRead: line => core.handleLine(line)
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

    // Never started or never got ready: treat the core as missing.
    Timer {
        id: startTimeout

        interval: 3000
        onTriggered: {
            if (!core.available) {
                console.warn("isla-files did not start; pickers use the desktop dialog");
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
