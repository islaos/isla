// Monitor commands: hyprctl reads and evals through one queue, the settle pause Hyprland needs after a write, and the revert file an island that stops mid-countdown leaves.
import QtQuick
import qs.services.core
import qs.services.display
import "monitor-rule.js" as Rule

Item {
    id: io

    property string revertFile: ""

    function read(then) {
        cmd.run("hyprctl -j monitors", [], (code, out) => { // i18n: not text
            let all = [];
            try {
                all = JSON.parse(out).filter(m => !m.disabled).map(m => Screens.withModes(m));
            } catch (e) {}
            then(all);
        });
    }

    // `done(ok)`, ok only when hyprctl eval answered "ok".
    function write(lines, done) {
        cmd.run("hyprctl eval \"$1\"", [lines.join("\n")], (code, out) => { // i18n: not text
            if (done)
                done(code === 0 && Rule.allOk(out));
        });
    }

    function settle(then) {
        settleTimer.then = then;
        settleTimer.restart();
    }

    // The rules to put back and the deadline, saved before anything is written.
    function stash(lines, deadline) {
        cmd.run("mkdir -p \"${1%/*}\" && printf '%s' \"$2\" >\"$1.tmp\" && mv \"$1.tmp\" \"$1\"", [revertFile, JSON.stringify({ // i18n: not text
                lines: lines,
                deadline: deadline
            })]);
    }

    function drop() {
        cmd.run("rm -f \"$1\"", [revertFile]); // i18n: not text
    }

    // `then(lines)` with the rules a stopped island left, which is then deleted.
    function recover(then) {
        cmd.run("[ -r \"$1\" ] && cat \"$1\" && rm -f \"$1\"", [revertFile], (code, out) => { // i18n: not text
            if (code !== 0)
                return;
            try {
                then(JSON.parse(out).lines ?? []);
            } catch (e) {
                console.warn("isla: monitor-revert.json does not parse"); // i18n: not text
            }
        });
    }

    CommandQueue {
        id: cmd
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
