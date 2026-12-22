pragma Singleton

// The NixOS switch: its phase and build counts from isla-system's switch socket, the run the island starts (SwitchRun) with its cancel and its password wait, how it ended, and whether the island still shows it.
import QtQuick
import Quickshell
import qs.services.core
import "switch-result.js" as Result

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
    property string state: "idle" // i18n: not text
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
    // polkit asks for a process of the island's run (SwitchHold), and the
    // island yields its grab and keyboard to that dialog while it shows.
    readonly property bool waiting: hold.waiting
    readonly property bool asking: hold.asking
    readonly property bool holdsIsland: hold.holdsIsland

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

    // The island's run ended (SwitchRun.ended).
    function finish(r) {
        ownRun = true;
        stale = true;
        note(Result.resultOf(r), r.ended);
        // 126: the password dialog was dismissed, nothing switched; as
        // calm as a cancel.
        if (r.cancelled || r.code === 126) {
            state = "idle";
            dismiss();
            return;
        }
        status = r.code < 0 ? 1 : r.code;
        error = Result.errorOf(r) || error;
        dismissed = false;
        if (r.code === 0) {
            lingering = true;
            linger.restart();
        }
        state = r.code === 0 || r.code === 4 ? "done" : "failed";
    }

    SwitchHold {
        id: hold

        pid: SwitchRun.pid
    }

    Timer {
        id: linger

        interval: 4000
        onTriggered: root.lingering = false
    }

    SwitchFeed {
        sw: root
    }
}
