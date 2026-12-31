// Hyprland options through hyprctl, one command at a time and in order: read options as numbers and zero them in one call, set them with `eval hl.config`, each reporting back.
import QtQuick
import Quickshell.Io

// Game mode's runner. swap() reads every option and sets each to 0 in one
// `hyprctl -j --batch "getoption a ; getoption b ; eval hl.config(...)"`,
// so nothing can land between the read and the write (a config reload);
// done(values) gets each as an int (a bool on newer Hyprland counts 0 or
// 1), null when it could not be read. set() writes values in one `eval`,
// skipping nulls, and calls done(ok), ok only on a zero exit (a process
// that never started is not ok). Jobs queue and each is one process,
// started only once the one before has stopped.
Process {
    id: hyprctl

    property var jobs: []
    property var job: null
    property bool exited: false

    function luaValue(v) {
        if (typeof v === "string")
            return JSON.stringify(v);
        if (typeof v === "boolean" || typeof v === "number")
            return String(v);
        const entries = Object.keys(v).map(k => k + " = " + luaValue(v[k]));
        return "{ " + entries.join(", ") + " }";
    }

    function configExpr(options, values) {
        const tree = {};
        let count = 0;
        options.forEach((o, i) => {
            if (values[i] === null || values[i] === undefined)
                return;
            const parts = o.split(/[:.]/);
            let cur = tree;
            for (let j = 0; j < parts.length - 1; j++) {
                if (!cur[parts[j]])
                    cur[parts[j]] = {};
                cur = cur[parts[j]];
            }
            cur[parts[parts.length - 1]] = values[i];
            count++;
        });
        return count > 0 ? "hl.config(" + luaValue(tree) + ")" : "";
    }

    function swap(options, done) {
        const expr = configExpr(options, options.map(() => 0));
        const words = options.map(o => "getoption " + o).concat(expr ? ["eval " + expr] : []); // i18n: not text
        push({
            command: ["hyprctl", "-j", "--batch", words.join(" ; ")],
            options: options,
            done: done
        });
    }

    function set(options, values, done) {
        const expr = configExpr(options, values);
        if (expr === "") {
            if (done)
                done(true);
            return;
        }
        push({
            command: ["hyprctl", "eval", expr],
            written: done ?? null
        });
    }

    function push(j) {
        jobs = jobs.concat([j]);
        if (job === null)
            next();
    }

    function next() {
        if (job !== null)
            return;
        job = jobs.length > 0 ? jobs[0] : null;
        jobs = jobs.slice(1);
        if (job === null)
            return;
        exited = false;
        command = job.command;
        running = true;
    }

    function finish(ok) {
        const j = job;
        if (j === null)
            return;
        job = null;
        if (j.written)
            j.written(ok);
        Qt.callLater(next);
    }

    // The value of each option in `text`, null where it is missing.
    function values(text, options) {
        const found = {};
        for (const block of String(text).match(/\{[^{}]*\}/g) ?? []) {
            try {
                const j = JSON.parse(block);
                found[j.option] = "int" in j ? j.int : "bool" in j ? (j.bool ? 1 : 0) : null;
            } catch (e) {}
        }
        return options.map(o => found[o] ?? null);
    }

    // Quickshell ends the stream before the process stops, so the values
    // are in by then.
    stdout: StdioCollector {
        onStreamFinished: if (hyprctl.job && hyprctl.job.done)
            hyprctl.job.done(hyprctl.values(text, hyprctl.job.options))
    }

    onExited: code => {
        exited = true;
        finish(code === 0);
    }
    // Stopped with no exit (it never started): after `exited` had its turn.
    onRunningChanged: if (!running) {
        const j = job;
        Qt.callLater(() => {
            if (!hyprctl.exited && hyprctl.job === j)
                hyprctl.finish(false);
        });
    }
}
