pragma ComponentBehavior: Bound

// The connect and disconnect commands: one connect runs at a time, a newer one waits and wins, and a disconnect runs at once and cancels a connect in flight.
import QtQuick
import ".."
import Quickshell

Scope {
    id: root

    // The CLI to run (NordVpn's `cli`).
    required property string cli
    // A connect or disconnect is running.
    readonly property bool running: connectProc.running || disconnectProc.running

    // The country a newer connect waits to run; null when none waits.
    property var queued: null
    property bool cancelled: false

    // A command started or ended: a status read taken before is stale.
    signal started
    // Nothing is left to run: the state should be read again.
    signal settled
    signal failed(string out)

    function connect(id) {
        if (running)
            queued = id;
        else
            begin(id);
    }

    function disconnect() {
        queued = null;
        if (disconnectProc.running)
            return;
        cancelled = connectProc.running;
        started();
        disconnectProc.start(["disconnect"]);
    }

    function begin(id) {
        queued = null;
        cancelled = false;
        started();
        connectProc.start(id ? ["connect", id] : ["connect"]);
    }

    function next() {
        started();
        if (queued !== null && !running)
            begin(queued);
        else
            settled();
    }

    CliProcess {
        id: connectProc

        cli: root.cli
        onDone: (out, code) => {
            if (code !== 0 && !root.cancelled && root.queued === null)
                root.failed(out);
            root.next();
        }
    }

    CliProcess {
        id: disconnectProc

        cli: root.cli
        onDone: (out, code) => {
            if (code !== 0 && !/not connected/i.test(out))
                root.failed(out);
            root.next();
        }
    }
}
