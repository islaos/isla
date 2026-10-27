// Isla Viewer's Move to Trash and its Undo: the trash job through Isla Files' core, the item's place in the Trash from the job's results, and the restore that brings it back.
import QtQuick
import qs.apps.files

// `trash(entry, index)` sends the file to the Trash at once (no question);
// `moved(entry, index)` lets the viewer drop it from the folder straight
// away, and `failed(entry, index, error)` puts it back when the job
// fails. The job's `results` hold the item's path inside the Trash
// (packages/isla-files: trash_jobs.rs), which `undo()` restores; Undo
// asked before the job ends waits for it. `restored(entry, index)` asks
// the viewer to show the file again, as the restore job left it (its
// `results[0]`: the old path, or a keep-both name beside it when that
// was taken). Only the last trash can be undone.
// `forget()` (a new open) drops what the jobs still on their way would
// tell the viewer; an Undo already asked still restores the file.
QtObject {
    id: trash

    // {entry, index, item ("" until the job ends), undoWanted, era}.
    property var last: null
    // Work for when a job ends, by job id.
    property var followups: ({})
    // Bumped by forget(): a job started before it reports nothing.
    property int era: 0

    signal moved(var entry, int index)
    signal failed(var entry, int index, string error)
    signal restored(var entry, int index)

    readonly property Connections jobs: Connections {
        target: Files

        function onJobEvent(job) {
            trash.ended(job);
        }
    }

    function trash(entry, index) {
        const mine = {
            "entry": entry,
            "index": index,
            "item": "",
            "undoWanted": false,
            "era": era
        };
        last = mine;
        moved(entry, index);
        follow("trash", [entry.path], job => {
            if (job.state !== "done") {
                if (trash.last === mine)
                    trash.last = null;
                if (mine.era === trash.era)
                    trash.failed(entry, index, job.error || "The file was not moved to Trash");
                return;
            }
            mine.item = job.results && job.results.length ? job.results[0] : "";
            if (mine.undoWanted)
                trash.restore(mine);
        });
    }

    function undo() {
        const mine = last;
        if (!mine)
            return;
        last = null;
        if (mine.item === "")
            mine.undoWanted = true;
        else
            restore(mine);
    }

    function forget() {
        last = null;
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
