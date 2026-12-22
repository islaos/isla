// How a recording starts: record.sh pick (the region) or focused (the monitor), then record.sh start with the target, audio, pointer and folder; the result goes back to Recorder (follow, fail, attach).
import QtQuick
import Quickshell
import qs.services.state
import qs.services.tools
import "../capture/folders.js" as Folders
import "../text/names.js" as Names
import "record-state.js" as State

QtObject {
    id: root

    // The Recorder singleton and its CommandQueue.
    required property var rec
    required property var queue

    function begin(kind, audio) {
        if (kind === "region") {
            rec.phase = "picking";
            queue.run("bash \"$1\" pick", [rec.script], (code, out) => { // i18n: not text
                ToolRun.finish();
                const parts = out.trim().split(" ");
                if (code === 0 && parts[0])
                    launch(parts[0], parts[1] || "", audio);
                else
                    rec.fail(code === 10 ? "" : State.NO_REGION);
            });
            return;
        }
        queue.run("bash \"$1\" focused", [rec.script], (code, out) => { // i18n: not text
            ToolRun.finish();
            const name = out.trim();
            if (name)
                launch(name, name, audio);
            else
                rec.fail(State.NO_MONITOR);
        });
    }

    // The pointer and the folder are Capture's Options (state.json).
    function launch(target, monitor, audio) {
        rec.phase = "starting";
        const folder = Folders.path("record", IslaState.saved.recordFolder, n => Quickshell.env(n));
        queue.run("bash \"$1\" start \"$2\" \"$3\" \"$4\" \"$5\" \"$6\"", [rec.script, target, monitor, audio, IslaState.saved.recordPointer ? "yes" : "no", folder], (code, out) => { // i18n: not text
            const s = State.parse(out);
            if (code === 0 && s && s.state === "recording") {
                rec.follow(s);
            } else if (code === 12) {
                rec.phase = "idle";
                rec.attach();
            } else {
                rec.fail(s && s.error ? Names.safe(s.error, State.NOT_STARTED) : State.NOT_STARTED);
            }
        });
    }
}
