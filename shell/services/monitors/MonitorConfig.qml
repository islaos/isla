pragma Singleton

// The monitors' resolution, scale and refresh rate for this session only (Hyprland's `hl.monitor` via `hyprctl eval`): each change is read back, its neighbours placed from the size Hyprland really gave, and the old rules come back after 15 s unless kept, even across an island restart.
import QtQuick
import Quickshell
import "monitors.js" as Rules
import "monitor-rule.js" as Rule

// Decision 8, runtime only: nothing is written to a config file, and a
// Hyprland reload brings Nix's rules back. apply() reads the monitors
// fresh, writes the monitor's rule with its neighbours' (those right of or
// below it, moved by the size asked, in an order that never overlaps),
// reads them again 300 ms later and compares (hyprctl --batch exits 0
// whatever happened: its replies and the read-back are what count), then
// moves the neighbours again if Hyprland gave another size. Before any write, the rules to
// put back and the deadline go to $XDG_RUNTIME_DIR/isla/monitor-revert.json:
// start() applies and deletes a file left by an island that stopped
// mid-countdown; Keep and the revert delete it. Keep and the revert wait
// for a change still being placed (`busy`), so neither splits a monitor
// from its moved neighbours. `left` counts down whole
// seconds, and its timer runs only while a change waits.
Singleton {
    id: root

    readonly property int revertAfter: 15
    readonly property string revertFile: (Quickshell.env("XDG_RUNTIME_DIR") || "/tmp") + "/isla/monitor-revert.json" // i18n: not text
    // The rules to put back, [line], or null while nothing waits.
    property var restore: null
    property real deadline: 0
    property int left: 0
    property string error: ""
    // A change is being written and read back (its neighbours too).
    property bool busy: false
    // Keep pressed while busy: honoured once the change is in place, so
    // the neighbours' move is kept with it.
    property bool keepWhenDone: false

    readonly property bool pending: restore !== null
    readonly property var monitors: list.monitors

    // Queries forwarded to the list, so callers keep MonitorConfig.find(name) and the rest.
    readonly property var refresh: list.refresh
    readonly property var find: list.find
    readonly property var rates: list.rates
    readonly property var scales: list.scales
    // [{ key: "2560x1440", w, h, native }], largest first.
    readonly property var resolutions: list.resolutions

    // The resolution `key` ("1920x1080"), its rate and scale made to fit.
    function setResolution(name, key) {
        apply(name, old => Rules.modeChange(old, key));
    }

    // A file a stopped island left: its rules go back now.
    function start() {
        io.recover(lines => io.write(lines, null));
    }

    // `change` is { scale }, { refreshRate }, or a function of the monitor
    // as read now giving the change (null for none).
    function apply(name, change) {
        if (busy)
            return;
        busy = true;
        keepWhenDone = false;
        error = "";
        io.read(all => {
            const old = all.find(m => m.name === name);
            const wanted = old ? (typeof change === "function" ? change(old) : change) : null;
            if (!wanted) {
                busy = false;
                return;
            }
            const asked = Object.assign({}, old, wanted);
            // The neighbours move in the same batch (see Rule.plan).
            const plan = Rule.plan(all, old, asked);
            remember(plan.restore, all);
            io.write(plan.lines, ok => io.settle(() => root.placed(all, asked, ok)));
        });
    }

    // After the change: what Hyprland made of it, then its neighbours
    // moved again when the size it really has is not the one asked.
    function placed(all, asked, ok) {
        io.read(now => {
            if (now.length > 0)
                list.readBack = now;
            const got = now.find(m => m.name === asked.name);
            root.error = !ok ? qsTrId("monitors.monitorConfig.hyprlandDidNotTakeThe") : Rule.mismatch(asked, got);
            const moved = got ? Rules.neighbours(now, asked, got) : [];
            if (moved.length === 0)
                return root.done();
            root.remember(moved.map(m => all.find(a => a.name === m.name) ?? m), all);
            io.write(moved.map(m => Rule.line(m, now)), ok2 => {
                if (!ok2)
                    root.error = qsTrId("monitors.monitorConfig.hyprlandDidNotMoveThe");
                io.settle(() => root.done());
            });
        });
    }

    function done() {
        busy = false;
        refresh();
        if (keepWhenDone) {
            keepWhenDone = false;
            keep();
        } else {
            tick();
        }
    }

    // Each monitor's rule as it was before its first unkept change, saved
    // before anything is written.
    function remember(before, all) {
        restore = Rule.remembered(restore ?? [], before, all);
        deadline = Date.now() + revertAfter * 1000;
        tick();
        io.stash(restore, deadline);
    }

    function keep() {
        if (busy) {
            keepWhenDone = true;
            return;
        }
        restore = null;
        io.drop();
    }

    function revert() {
        const lines = restore ?? [];
        restore = null;
        io.drop();
        if (lines.length > 0)
            io.write(lines, ok => {
                if (!ok)
                    root.error = qsTrId("monitors.monitorConfig.hyprlandDidNotTakeTheOld");
                io.settle(() => root.refresh());
            });
    }

    function tick() {
        left = Math.max(0, Math.ceil((deadline - Date.now()) / 1000));
        // A change still being placed reverts once it is (done() ticks).
        if (pending && left === 0 && !busy)
            revert();
    }

    MonitorList {
        id: list

        io: io
    }

    MonitorIo {
        id: io

        revertFile: root.revertFile
    }

    Timer {
        interval: 1000
        repeat: true
        running: root.pending
        onTriggered: root.tick()
    }
}
