pragma Singleton

// The launcher's calculator and unit converter: qalc (libqalculate) in a bubblewrap sandbox, one run per query after a 180 ms pause in typing, stale runs killed, queries that reach outside refused.
import QtQuick
import Quickshell
import Quickshell.Io
import "calc.js" as Calc

// ask() is called on every change of the query; a run starts only once the
// typing pauses (never a process per keystroke), and a run still going
// when the next one is due is killed and its answer dropped. `result`
// stays on screen while the next query computes, so the block never
// blinks; `failed` says qalc could not read the latest one, or that the
// filter refused it (calc.js), which never starts qalc. The filter is
// defence in depth; the boundary is qalc's bubblewrap sandbox. copy()
// hands over the answer to the query on screen only: one that is still
// waiting for its pause runs at once, and `waiting` holds until it is
// back; cancel() (the launcher hidden) drops it.
Singleton {
    id: root

    // The query the result answers, and qalc's answer ("26.10 mi").
    property string asked: ""
    property string result: ""
    property bool failed: false
    readonly property string left: Calc.left(asked)
    readonly property bool waiting: pending !== null

    property string wanted: ""
    property bool queued: false
    // { query, then }: an Enter waiting for its query's answer.
    property var pending: null

    // Where qalc's settings, definitions and exchange rates are, bound read
    // only into its sandbox (the isla sandbox's own XDG dirs there).
    readonly property string home: Quickshell.env("HOME") || "/" // i18n: not text
    readonly property var dirs: ({
            // i18n: not text
            config: Quickshell.env("XDG_CONFIG_HOME") || home + "/.config",
            // i18n: not text
            data: Quickshell.env("XDG_DATA_HOME") || home + "/.local/share",
            // i18n: not text
            cache: Quickshell.env("XDG_CACHE_HOME") || home + "/.cache"
        })
    // qalc is found through the service's PATH; inside the sandbox only
    // its Nix store entries exist.
    readonly property string path: Quickshell.env("PATH") || "" // i18n: not text

    // A plain query that reads as a sum or a conversion (calc.js).
    function looksLikeMath(query) {
        return Calc.looksLikeMath(query);
    }

    // `then(result)` once the answer to `query` is in; nothing when qalc
    // cannot read it.
    function copy(query, then) {
        const runningIt = proc.running && proc.query === query && !queued;
        if (asked === query && !pause.running && !runningIt) {
            if (!failed)
                then(result);
            return;
        }
        pending = {
            query: query,
            then: then
        };
        wanted = query;
        // Its run is out already: its answer completes the copy.
        if (runningIt)
            return;
        pause.stop();
        run();
    }

    // The launcher closed or went under something: an Enter still waiting
    // for its answer copies nothing (a later answer would overwrite the
    // clipboard behind the user's back), and a running qalc stops.
    function cancel() {
        ask("");
        pending = null;
    }

    function ask(query) {
        wanted = query;
        if (pending && pending.query !== query)
            pending = null;
        if (query === "") {
            pause.stop();
            if (proc.running)
                proc.running = false;
            asked = "";
            result = "";
            failed = false;
            return;
        }
        pause.restart();
    }

    function run() {
        if (proc.running) {
            queued = true;
            proc.running = false;
            return;
        }
        proc.query = wanted;
        if (Calc.refused(wanted)) {
            answer(wanted, 1, "");
            return;
        }
        proc.code = -1;
        proc.out = null;
        proc.command = Calc.args(wanted, dirs, path);
        proc.running = true;
    }

    function answer(query, code, text) {
        asked = query;
        failed = code !== 0 || text === "";
        result = failed ? "" : text.split("\n").pop();
        const p = pending;
        if (p && p.query === query) {
            pending = null;
            if (!failed)
                p.then(result);
        }
    }

    Timer {
        id: pause

        interval: 180
        onTriggered: root.run()
    }

    // qalc itself, no shell around it, so killing a stale run stops the
    // work. Its exit code and its output arrive apart, in either order:
    // take() runs once both are in.
    Process {
        id: proc

        property string query: ""
        property int code: -1
        property var out: null

        function take() {
            if (code < 0 || out === null || root.queued || query !== root.wanted)
                return;
            root.answer(query, code, out.trim());
        }

        onRunningChanged: if (!running && root.queued) {
            root.queued = false;
            Qt.callLater(root.run);
        }
        onExited: exitCode => {
            code = exitCode;
            take();
        }

        stdout: StdioCollector {
            onStreamFinished: {
                proc.out = text;
                proc.take();
            }
        }
    }
}
