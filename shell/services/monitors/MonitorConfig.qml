pragma Singleton

// The monitors' resolution, scale and refresh rate for this session only (Hyprland's `keyword monitor`): each change is read back, its neighbours placed from the size Hyprland really gave, and the old rules come back after 15 s unless kept, even across an island restart.
import QtQuick
import Quickshell
import Quickshell.Hyprland
import qs.services.core
import qs.services.display
import "monitors.js" as Rules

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
    readonly property string revertFile: (Quickshell.env("XDG_RUNTIME_DIR") || "/tmp") + "/isla/monitor-revert.json"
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
    // The monitors as `hyprctl -j monitors` last answered, read on refresh()
    // and after every change (Quickshell's lastIpcObject updates without
    // notifying, so the rows would keep the old scale). Until the first
    // answer, Quickshell's own copy of that same answer (`seeded`: modes,
    // positions, scale, refresh rate), so Displays lays out whole on its
    // first open and the read only corrects it, never pushes it down.
    property var readBack: []
    readonly property var seeded: Hyprland.monitors.values.map(m => m.lastIpcObject).filter(o => o && typeof o.name === "string" && typeof o.width === "number" && !o.disabled).map(o => Screens.withModes(o))
    readonly property var monitors: readBack.length > 0 ? readBack : seeded

    function refresh() {
        read(all => {
            if (all.length > 0)
                root.readBack = all;
        });
        Hyprland.refreshMonitors();
    }

    function find(name) {
        return monitors.find(m => m.name === name) ?? null;
    }

    function rates(name) {
        const m = find(name);
        return m ? Rules.rates(m, 4) : [];
    }

    function scales(name) {
        const m = find(name);
        return m ? Rules.scales(m) : [];
    }

    // [{ key: "2560x1440", w, h, native }], largest first.
    function resolutions(name) {
        const m = find(name);
        return m ? Rules.resolutions(m) : [];
    }

    // The resolution `key` ("1920x1080"), its rate and scale made to fit.
    function setResolution(name, key) {
        apply(name, old => Rules.modeChange(old, key));
    }

    // A file a stopped island left: its rules go back now.
    function start() {
        cmd.run("[ -r \"$1\" ] && cat \"$1\" && rm -f \"$1\"", [revertFile], (code, out) => {
            if (code !== 0)
                return;
            try {
                write(JSON.parse(out).lines ?? [], null);
            } catch (e) {
                console.warn("isla: monitor-revert.json does not parse");
            }
        });
    }

    // `change` is { scale }, { refreshRate }, or a function of the monitor
    // as read now giving the change (null for none).
    function apply(name, change) {
        if (busy)
            return;
        busy = true;
        keepWhenDone = false;
        error = "";
        read(all => {
            const old = all.find(m => m.name === name);
            if (!old) {
                busy = false;
                return;
            }
            const wanted = typeof change === "function" ? change(old) : change;
            if (!wanted) {
                busy = false;
                return;
            }
            const asked = Object.assign({}, old, wanted);
            // The neighbours move in the same batch, by the size asked;
            // when they step away (it grows) they go first, so Hyprland
            // never lays out an overlap and never warns about one.
            const ahead = Rules.neighbours(all, old, asked);
            const before = ahead.map(m => all.find(a => a.name === m.name));
            const grows = ahead.some((m, i) => m.x > before[i].x || m.y > before[i].y);
            // The way back runs the other way round: undoing a shrink
            // grows it, so then its neighbours step back out first.
            remember(grows ? [old].concat(before) : before.concat([old]), all);
            const mine = [Rules.line(asked, all)], theirs = ahead.map(m => Rules.line(m, all));
            write(grows ? theirs.concat(mine) : mine.concat(theirs), ok => settle(() => root.placed(all, asked, ok)));
        });
    }

    // After the change: what Hyprland made of it, then its neighbours
    // moved again when the size it really has is not the one asked.
    function placed(all, asked, ok) {
        read(now => {
            if (now.length > 0)
                root.readBack = now;
            const got = now.find(m => m.name === asked.name);
            root.error = !ok ? "Hyprland did not take the change." : Rules.mismatch(asked, got);
            const moved = got ? Rules.neighbours(now, asked, got) : [];
            if (moved.length === 0) {
                root.done();
                return;
            }
            root.remember(moved.map(m => all.find(a => a.name === m.name) ?? m), all);
            root.write(moved.map(m => Rules.line(m, now)), ok2 => {
                if (!ok2)
                    root.error = "Hyprland did not move the other monitors.";
                root.settle(() => root.done());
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
        const kept = restore ?? [];
        const fresh = before.filter(m => !kept.some(l => l.startsWith(m.name + ",")));
        restore = kept.concat(fresh.map(m => Rules.line(m, all)));
        deadline = Date.now() + revertAfter * 1000;
        tick();
        cmd.run("mkdir -p \"${1%/*}\" && printf '%s' \"$2\" >\"$1.tmp\" && mv \"$1.tmp\" \"$1\"", [revertFile, JSON.stringify({
                lines: restore,
                deadline: deadline
            })]);
    }

    function keep() {
        if (busy) {
            keepWhenDone = true;
            return;
        }
        restore = null;
        cmd.run("rm -f \"$1\"", [revertFile]);
    }

    function revert() {
        const lines = restore ?? [];
        restore = null;
        cmd.run("rm -f \"$1\"", [revertFile]);
        if (lines.length > 0)
            write(lines, ok => {
                if (!ok)
                    root.error = "Hyprland did not take the old settings back.";
                root.settle(() => root.refresh());
            });
    }

    function read(then) {
        cmd.run("hyprctl -j monitors", [], (code, out) => {
            let all = [];
            try {
                all = JSON.parse(out).filter(m => !m.disabled).map(m => Screens.withModes(m));
            } catch (e) {}
            then(all);
        });
    }

    // `done(ok)`, ok only when every reply was "ok".
    function write(lines, done) {
        cmd.run("words=''; for l in \"$@\"; do words=\"$words${words:+ ; }keyword monitor $l\"; done; hyprctl --batch \"$words\"", lines, (code, out) => {
            if (done)
                done(code === 0 && Rules.allOk(out));
        });
    }

    function settle(then) {
        settleTimer.then = then;
        settleTimer.restart();
    }

    function tick() {
        left = Math.max(0, Math.ceil((deadline - Date.now()) / 1000));
        // A change still being placed reverts once it is (done() ticks).
        if (pending && left === 0 && !busy)
            revert();
    }

    CommandQueue {
        id: cmd
    }

    Timer {
        interval: 1000
        repeat: true
        running: root.pending
        onTriggered: root.tick()
    }

    // Hyprland lays the monitors out after the reply: read them after.
    Timer {
        id: settleTimer

        property var then: null

        interval: 300
        onTriggered: {
            const f = then;
            then = null;
            if (f)
                f();
        }
    }
}
