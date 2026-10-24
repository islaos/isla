pragma Singleton

// The isla-system helper (packages/isla-system): one process for the whole session, its requests and events (Bluetooth pairing, session, power holds, GameMode, the System glance's sampler), and `resumed` when the machine wakes up.
import QtQuick
import Quickshell

// Started once (shell.qml calls start()) and kept running: the pairing
// agent must be registered before any pairing starts. Its events come out
// as `event(message)` for the services that read them (services/bluetooth,
// services/power, services/sampler); `request(cmd, args,
// cb)` sends a command, cb(ok, result or error code). `resumed` fires when
// logind says the machine woke up (PROTOCOL.md, "Resume"): QML timers run
// on the monotonic clock, which stops while asleep, so anything waiting on
// a wall clock deadline (Keep awake, night light) checks it then. The
// helper blocks on D-Bus while idle, so running it costs nothing.
Singleton {
    id: root

    readonly property bool available: helper.available
    // Never started, or stopped too often: gone for the session.
    readonly property bool failed: helper.failed

    signal event(var message)
    signal resumed
    signal stopped

    function start() {
        helper.wanted = true;
    }

    function request(cmd, args, cb) {
        helper.request(cmd, args, cb);
    }

    CoreProcess {
        id: helper

        binary: Quickshell.env("ISLA_SYSTEM_BIN") || "isla-system"
        name: "isla-system"
        onEvent: m => {
            if (m.event === "ready")
                helper.markReady();
            else if (m.event === "resumed")
                root.resumed();
            else
                root.event(m);
        }
        onStopped: root.stopped()
    }
}
