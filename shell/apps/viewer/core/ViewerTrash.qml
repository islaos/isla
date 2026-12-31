// Isla Viewer's Move to Trash and its Undo: the trash job through Isla Files' core, the item's place in the Trash from the job's results, and the restore that brings it back.
import QtQuick
import qs.apps.files

// `trash(entry, index)` sends the file to the Trash at once (no question);
// `moved(entry, index)` lets the viewer drop it from the folder only once
// the job ends well, and `failed(entry, error)` says why it did not: nothing
// is claimed before the file is gone. The job's `results` hold the item's
// path inside the Trash (packages/isla-files: trash_jobs.rs), which
// `undo()` restores. `restored(entry, index)` asks the viewer to show the
// file again, as the restore job left it (its `results[0]`: the old path, or
// a keep-both name beside it when that was taken). Only the last trash can
// be undone. `forget()` (a new open) drops what the jobs still on their way
// would tell the viewer.
QtObject {
    id: trash

    // {entry, index, item, era}.
    property var last: null
    // Paths with a trash job on its way.
    property var sending: ({})
    // Work for when a job ends, by job id.
    property var followups: ({})
    // Bumped by forget(): a job started before it reports nothing.
    property int era: 0

    signal moved(var entry, int index)
    signal failed(var entry, string error)
    signal restored(var entry, int index)

    readonly property Connections jobs: Connections {
        target: Files

        function onJobEvent(job) {
            trash.ended(job);
        }
    }

    function trash(entry, index) {
        const path = entry.path;
        if (sending[path])
            return;
        sending[path] = true;
        const started = era;
        follow("trash", [path], job => {
            delete trash.sending[path];
            if (started !== trash.era)
                return;
            if (job.state !== "done") {
                trash.failed(entry, job.error || qsTrId("viewer.viewerTrash.theFileWasNotMoved"));
                return;
            }
            trash.last = {
                "entry": entry,
                "index": index,
                "item": job.results && job.results.length ? job.results[0] : "",
                "era": started
            };
            trash.moved(entry, index);
        });
    }

    function undo() {
        const mine = last;
        if (!mine || mine.item === "")
            return;
        last = null;
        restore(mine);
    }

    function forget() {
        last = null;
        sending = {};
        era++;
    }

    function restore(mine) {
        follow("restore", [mine.item], job => {
            const back = job.results && job.results.length ? job.results[0] : "";
            if (job.state !== "done" || back === "" || mine.era !== trash.era)
                return;
            trash.restored(Object.assign({}, mine.entry, {
                "path": back,
                "name": back.slice(back.lastIndexOf("/") + 1)
            }), mine.index);
        });
    }

    // Sends `cmd` on `paths`; `then(job)` runs once the job it starts
    // ends (a quick job may end before its reply: Files keeps finished
    // jobs for a moment, so look there first).
    function follow(cmd, paths, then) {
        Files.request(cmd, {
            "paths": paths
        }, (ok, result) => {
            if (!ok) {
                then({
                    "state": "failed",
                    "error": String(result)
                });
                return;
            }
            const known = Files.jobs[result.job];
            if (known && (known.state === "done" || known.state === "failed" || known.state === "cancelled")) {
                then(known);
                return;
            }
            const next = Object.assign({}, trash.followups);
            next[result.job] = then;
            trash.followups = next;
        });
    }

    function ended(job) {
        if (job.state !== "done" && job.state !== "failed" && job.state !== "cancelled")
            return;
        const then = followups[job.job];
        if (!then)
            return;
        const next = Object.assign({}, followups);
        delete next[job.job];
        followups = next;
        then(job);
    }
}
