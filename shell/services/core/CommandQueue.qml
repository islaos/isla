// Shell commands run one at a time in the order asked, each answered with its exit code and output (the clipboard, the monitors, the sound cards).
import QtQuick
import Quickshell.Io

// A script runs through `sh -c` with its arguments as $1..., and its exit
// code appended to stdout, so a single StdioCollector carries both (like
// the VPN's CliProcess). Commands never overlap: a write asked while a
// read runs waits for it.
Process {
    id: proc

    property var queue: []
    property var current: null

    // `done(code, out)` is called once the command ends; may be omitted.
    function run(script, args, done) {
        queue.push({
            script: script,
            args: args,
            done: done
        });
        next();
    }

    function next() {
        if (running || current !== null || queue.length === 0)
            return;
        current = queue.shift();
        command = ["sh", "-c", current.script + "\necho \"isla-exit:$?\"", "sh"].concat(current.args);
        running = true;
    }

    // The output may end before the process is reaped: the next command
    // starts once both are over.
    onRunningChanged: if (!running)
        Qt.callLater(next)

    stdout: StdioCollector {
        onStreamFinished: {
            const at = text.lastIndexOf("isla-exit:");
            const job = proc.current;
            proc.current = null;
            if (job && job.done)
                job.done(at < 0 ? 1 : Number(text.slice(at + 10).trim()), at < 0 ? text : text.slice(0, at));
            Qt.callLater(proc.next);
        }
    }
}
