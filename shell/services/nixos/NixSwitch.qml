pragma Singleton

// The NixOS switch in progress, from isla-system's switch socket: running and its phase with build counts, then done or failed, and whether the island still shows it.
import QtQuick
import Quickshell
import qs.services.core

// The user's `switch` tees nix's internal-json log and two markers into
// isla-system's socket (packages/isla-system/PROTOCOL.md, "NixOS switch");
// the helper turns them into `switch` events, at most four a second. The
// glance shows while a switch runs, for 4 s after it ends well, and after a
// failure, or a switch whose new generation is active but some services
// failed (nixos-rebuild's status 4), until dismissed. At rest nothing runs here: the one timer starts
// when a switch ends.
Singleton {
    id: root

    // "idle", "running", "done" or "failed".
    property string state: "idle"
    // "evaluating", "downloading", "building" or "activating".
    property string phase: "evaluating"
    property int done: 0
    property int expected: 0
    property string error: ""
    // The switch script's exit status once it ended (4: switched, some
    // services failed).
    property int status: 0
    property bool dismissed: false
    property bool lingering: false

    readonly property bool running: state === "running"
    readonly property bool failed: state === "failed" && !dismissed
    readonly property bool unitsFailed: state === "done" && status === 4 && !dismissed
    // Waits for the user: a failure of either kind.
    readonly property bool needsDismiss: failed || unitsFailed
    readonly property bool shown: running || needsDismiss || lingering

    function dismiss() {
        dismissed = true;
        lingering = false;
        linger.stop();
    }

    function take(m) {
        const was = state;
        if (m.state === "running" && was !== "running") {
            dismissed = false;
            lingering = false;
            linger.stop();
        }
        phase = m.phase;
        done = m.done;
        expected = m.expected;
        error = m.error;
        status = m.status;
        if (m.state === "done" && was === "running" && m.status === 0) {
            lingering = true;
            linger.restart();
        }
        state = m.state;
    }

    Timer {
        id: linger

        interval: 4000
        onTriggered: root.lingering = false
    }

    Connections {
        target: IslaSystem

        function onEvent(m) {
            if (m.event === "switch")
                root.take(m);
        }

        // A restarted helper has lost the run: nothing to show.
        function onStopped() {
            if (root.state === "running")
                root.state = "idle";
        }
    }
}
