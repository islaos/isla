pragma Singleton

// The isla-system helper (packages/isla-system): one process for the whole session, its requests and events, for the Bluetooth pairing agent.
import QtQuick
import Quickshell

// Started once (shell.qml calls start()) and kept running: the pairing
// agent must be registered before any pairing starts. Its events come out
// as `event(message)` for the services that read them (services/bluetooth
// today, the System glance's sampler later); `request(cmd, args, cb)` sends
// a command, cb(ok, result or error code). The helper blocks on D-Bus while
// idle, so running it costs nothing.
Singleton {
    id: root

    readonly property bool available: helper.available

    signal event(var message)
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
            else
                root.event(m);
        }
        onStopped: root.stopped()
    }
}
