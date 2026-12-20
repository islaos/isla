// What drives NixSwitch: the island's own run (SwitchRun begins, ends or is found again) and isla-system's `switch` events, forwarded to the singleton that owns the state.
import QtQuick
import Quickshell
import qs.services.core
import "switch-result.js" as Result

Scope {
    id: root

    // The NixSwitch singleton.
    required property var sw

    // A leftover "running" of the island's ended run (see `stale`).
    function leftover(m) {
        const fresh = m.phase === "evaluating" && m.done === 0 && m.expected === 0;
        return sw.stale && m.state === "running" && !fresh;
    }

    function take(m) {
        if (leftover(m))
            return;
        sw.stale = false;
        if (m.state === "running" && sw.state !== "running")
            sw.begin(SwitchRun.active, false);
        // The island's run outlasts nix: only its unit's end ends it.
        if (m.state !== "running" && SwitchRun.active && sw.running) {
            sw.error = m.error;
            return;
        }
        sw.phase = m.phase;
        sw.done = m.done;
        sw.expected = m.expected;
        sw.error = m.error;
        sw.status = m.status;
        if (m.state !== "running" && sw.running)
            sw.endMarked(m.state === "failed" ? "failed" : m.status === 4 ? "units" : "done");
        sw.state = m.state;
    }

    Connections {
        target: SwitchRun

        function onBegun(resumed) {
            root.sw.begin(true, resumed);
        }

        function onEnded(r) {
            root.sw.finish(r);
        }

        // An end already shown, found again after an island restart: the
        // last result only, nothing shows.
        function onRecalled(r) {
            if (root.sw.state === "running")
                return;
            root.sw.ownRun = true;
            root.sw.note(Result.resultOf(r), r.ended);
        }
    }

    Connections {
        target: IslaSystem

        function onEvent(m) {
            if (m.event === "switch")
                root.take(m);
        }

        // A restarted helper has lost the run: nothing to show, unless
        // it is the island's own, which goes on.
        function onStopped() {
            if (root.sw.state === "running" && !SwitchRun.active)
                root.sw.state = "idle";
        }
    }
}
