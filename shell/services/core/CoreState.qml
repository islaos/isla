// CoreState: the data and signals of a CoreProcess (its binary, restart counters, pending callbacks and queues); CoreProcess adds the process and the protocol.
import QtQuick
import Quickshell

Scope {
    id: core

    required property string binary
    // The whole command, when the binary takes arguments.
    property var argv: []
    // The helper's name in log lines.
    property string name: "isla-files" // i18n: not text

    // Starts the process while true (and allowed, not held and not failed).
    property bool wanted: false
    // False for a helper whose app is off: it never starts, and requests
    // are dropped. Bind it where the helper is declared.
    property bool allowed: true
    // True while that answer is not known yet: requests wait.
    property bool held: false
    // Variables added to the process' environment.
    property var environment: ({})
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
}
