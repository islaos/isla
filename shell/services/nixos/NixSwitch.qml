pragma Singleton

// The NixOS switch: its phase and build counts from isla-system's switch socket, the run the island starts (SwitchRun) with its cancel and its password wait, how it ended, and whether the island still shows it.
import QtQuick
import Quickshell
import qs.services.core
import qs.services.polkit

// The user's `switch` tees nix's internal-json log and two markers into
// isla-system's socket (packages/isla-system/PROTOCOL.md, "NixOS switch");
// the helper turns them into `switch` events, at most four a second. A
// switch the island started (SwitchRun) is running from its start to its
// unit's end, whatever the socket says, and its exit status is the
// result: 0 switched, 4 switched with some services failed, anything
// else failed, or cancelled. The glance shows while a switch runs, for
// 4 s after it ends well, and after a failure (of either kind) until
// dismissed. At rest nothing runs here: the one timer starts when a
// switch ends.
Singleton {
    id: root

    // "idle", "running", "done" or "failed". The island's own run ends
    // by its exit status: 0 done, 4 done with failed services, 126 the
    // password dismissed (idle, like a cancel), anything else failed.
    property string state: "idle"
    // "evaluating", "downloading", "building" or "activating"; "" while
    // unknown (the island restarted under a switch it started).
    property string phase: "evaluating"
    property int done: 0
    property int expected: 0
    property string error: ""
    // The switch's exit status once it ended (4: switched, some services
    // failed).
    property int status: 0
    property bool dismissed: false
    property bool lingering: false
    // The switch running or last ended is the island's own (its log is
    // in SwitchLog), not one run in a terminal.
    property bool ownRun: false
    // How the last switch ended: "", "done", "units", "failed",
    // "cancelled" or "dismissed" (the password), and when (ms).
    property string lastResult: ""
    property real endedAt: 0
    // The island's run ended before the helper's did (a cancel kills nix
    // without the end marker): its later "running" events are that run's
    // leftovers, until a fresh run starts or the helper ends it.
    property bool stale: false

    readonly property bool running: state === "running"
    readonly property bool failed: state === "failed" && !dismissed
    readonly property bool unitsFailed: state === "done" && status === 4 && !dismissed
    // Waits for the user: a failure of either kind.
    readonly property bool needsDismiss: failed || unitsFailed
    readonly property bool shown: running || needsDismiss || lingering
    // A switch can start from the card.
    readonly property bool canSwitch: SwitchRun.available && !running && !SwitchRun.active
    // polkit asks for a process of the island's switch (its run's pid in
    // the request's ancestry, which isla-system reads from the kernel).
    readonly property bool waiting: SwitchRun.pid > 0 && Polkit.current !== null && (Polkit.current.ancestry ?? []).some(a => a.pid === SwitchRun.pid)
    // The island yields its grab and keyboard to the dialog that asks for
    // this switch's password: on while it shows, off once its window has
    // unmapped and 150 ms passed (as Modal.settle), so the keyboard the
    // compositor hands back on the unmap is not lost. Other requests keep
    // the island as it is.
    property bool holdsIsland: false
    readonly property bool asking: Polkit.shown && waiting
    onAskingChanged: if (asking) {
        release.stop();
        holdsIsland = true;
    } else {
        maybeRelease();
    }

    function maybeRelease() {
        if (holdsIsland && !asking && Polkit.mapped === 0)
            release.restart();
    }

    // Only before activation: a build or download stops cleanly, an
    // activation stopped halfway would leave the system between
    // generations.
    // The run reached its password or activation, once seen: the socket's
    // phase may go stale (a helper restart), so it never brings Cancel
    // back. A run found again after an island restart reads it from the
    // log ("activating", SwitchLog.activated).
    property bool reached: false
    readonly property bool pastBuild: reached || (ownRun && SwitchLog.activated)
    onWaitingChanged: if (waiting)
        reached = true
    onPhaseChanged: if (phase === "activating")
        reached = true
    // An unknown phase (found again mid-run) cancels once the log was
    // read and says nothing of an activation.
    readonly property bool cancellable: SwitchRun.phase === "running" && running && !waiting && !pastBuild && (["evaluating", "downloading", "building"].includes(phase) || (phase === "" && SwitchLog.ready))

    function dismiss() {
        dismissed = true;
        lingering = false;
        linger.stop();
    }

    function start() {
        if (!canSwitch || !SwitchRun.start())
            return;
        begin(true, false);
    }

    function cancel() {
        if (cancellable)
            SwitchRun.cancel();
    }

    // A run starts: fresh fields, unless one already shows.
    function begin(own, resumed) {
        if (state !== "running") {
            reached = false;
            phase = resumed ? "" : "evaluating";
            done = 0;
            expected = 0;
            error = "";
            status = 0;
        }
        ownRun = own;
        stale = false;
        dismissed = false;
        lingering = false;
        linger.stop();
        state = "running";
    }

    // A leftover "running" of the island's ended run (see `stale`).
    function leftover(m) {
        const fresh = m.phase === "evaluating" && m.done === 0 && m.expected === 0;
        return stale && m.state === "running" && !fresh;
    }

    function take(m) {
        if (leftover(m))
            return;
        stale = false;
        if (m.state === "running" && state !== "running")
            begin(SwitchRun.active, false);
        // The island's run outlasts nix: only its unit's end ends it.
        if (m.state !== "running" && SwitchRun.active && running) {
            error = m.error;
            return;
        }
        phase = m.phase;
        done = m.done;
        expected = m.expected;
        error = m.error;
        status = m.status;
        if (m.state !== "running" && running)
            endMarked(m.state === "failed" ? "failed" : m.status === 4 ? "units" : "done");
        state = m.state;
    }

    // The helper ended a switch the island did not start: linger after a
    // good one.
    function endMarked(result) {
        note(result, Date.now());
        if (result !== "done")
            return;
        lingering = true;
        linger.restart();
    }

    function note(result, at) {
        lastResult = result;
        endedAt = at;
    }

    // What an exit status means for the card: 0
    // switched, 4 with failed services, 126 the password dismissed.
    function resultOf(r) {
        if (r.cancelled)
            return "cancelled";
        if (r.code === 126)
            return "dismissed";
        return r.code === 0 ? "done" : r.code === 4 ? "units" : "failed";
    }

    // The island's run ended (SwitchRun.ended).
    function finish(r) {
        ownRun = true;
        stale = true;
        // 126: the password dialog was dismissed, nothing switched; as
        // calm as a cancel.
        if (r.cancelled || r.code === 126) {
            note(resultOf(r), r.ended);
            state = "idle";
            dismiss();
            return;
        }
        status = r.code < 0 ? 1 : r.code;
        if (r.error)
            error = r.error;
        // update-sys's own words for an activation that never ran
        //: 127 not authorized or no pkexec, 2 refused.
        else if (r.code === 127)
            error = "Not authorized, or pkexec is not available. Nothing was switched.";
        else if (r.code === 2)
            error = "The activation refused the new system. Nothing was switched.";
        const ok = r.code === 0 || r.code === 4;
        note(resultOf(r), r.ended);
        dismissed = false;
        if (r.code === 0) {
            lingering = true;
            linger.restart();
        }
        state = ok ? "done" : "failed";
    }

    Timer {
        id: release

        interval: 150
        onTriggered: root.holdsIsland = root.asking
    }

    Connections {
        target: Polkit

        function onMappedChanged() {
            root.maybeRelease();
        }
    }

    Timer {
        id: linger

        interval: 4000
        onTriggered: root.lingering = false
    }

    Connections {
        target: SwitchRun

        function onBegun(resumed) {
            root.begin(true, resumed);
        }

        function onEnded(r) {
            root.finish(r);
        }

        // An end already shown, found again after an island restart: the
        // last result only, nothing shows.
        function onRecalled(r) {
            if (root.state === "running")
                return;
            root.ownRun = true;
            root.note(root.resultOf(r), r.ended);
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
            if (root.state === "running" && !SwitchRun.active)
                root.state = "idle";
        }
    }
}
