// Base of the Desk's file operations: job tracking and the helpers every operation shares.
import QtQuick
import qs.apps.files
import qs.apps.files.browser
import "../../cloud/drive-paths.js" as DrivePaths

// DeskOps is this plus DeskOpsFiles, DeskOpsMake and its own shelf
// operations, each layer extending the one before. Callers see one
// DeskOps; `selection`, `history` and `confirm` are the Desk's DeskSelection,
// DeskHistory and ConfirmSheet.
QtObject {
    id: root

    required property FolderModel folder
    required property var selection
    required property var history
    required property var confirm
    // Picks turn off what moves, deletes or prints.
    property bool picking: false
    // Failed jobs toast only while the Desk is on screen.
    property bool shown: false

    // Work to do when a job ends, by job id.
    property var followups: ({})

    // The first job waiting for an answer about a name clash.
    readonly property var conflictJob: {
        for (const id in Files.jobs)
            if (Files.jobs[id].state === "conflict")
                return Files.jobs[id];
        return null;
    }

    signal toast(string text)

    readonly property Connections jobWatch: Connections {
        target: Files

        function onJobEvent(job) {
            root.jobEnded(job);
        }
    }

    function jobEnded(job) {
        if (job.state !== "done" && job.state !== "failed" && job.state !== "cancelled")
            return;
        // Trash counts live with the places, and a moved, trashed or
        // deleted bookmark leaves them.
        if (job.kind === "trash" || job.kind === "delete" || job.kind === "restore" || job.kind === "emptyTrash" || job.kind === "move")
            Files.refreshPlaces();
        const then = followups[job.job];
        if (then) {
            const next = Object.assign({}, followups);
            delete next[job.job];
            followups = next;
            then(job);
        }
        if (job.state === "failed" && shown)
            toast(job.error);
    }

    // Sends `cmd`; `then(job)` runs when the job it starts ends.
    function follow(cmd, args, then) {
        Files.request(cmd, args, (ok, result) => {
            if (!ok) {
                root.toast(String(result));
                return;
            }
            if (!then || result.job === undefined)
                return;
            // A quick job can end before its reply arrives; Files keeps
            // finished jobs for a moment, so look there first.
            const known = Files.jobs[result.job];
            if (known && (known.state === "done" || known.state === "failed" || known.state === "cancelled")) {
                then(known);
                return;
            }
            const next = Object.assign({}, root.followups);
            next[result.job] = then;
            root.followups = next;
        });
    }

    // A job's results get selected once listed, when made in `dir` and
    // `dir` is still on screen.
    function selectResults(job, dir, renaming) {
        if (job.state === "done" && job.results && job.results.length && dir === folder.path)
            history.reloadSelecting(job.results, renaming);
    }

    // Local paths only: copy, move, trash, delete and the shelf refuse
    // Drive entries (Drive has its own commands).
    function local(paths) {
        return paths.filter(p => !DrivePaths.isDrive(p));
    }

    // Local paths that may change: not in a packed backup (Files.drive.isReadOnly).
    function editable(paths) {
        return local(paths).filter(p => !Files.drive.isReadOnly(p));
    }

    // Copies or moves `paths` into `dir`; when `dir` is on screen the
    // results get selected once they show up. Read only sources (a packed
    // backup's files, which is how one is restored) are always copied.
    function transfer(paths, dir, copy, then) {
        const sources = local(paths).filter(p => p !== dir);
        const copies = copy || sources.some(p => Files.drive.isReadOnly(p));
        const sent = copies ? sources : sources.filter(p => Files.parentOf(p) !== dir);
        if (sent.length === 0 || !dir.startsWith("/") || Files.drive.isReadOnly(dir))
            return;
        follow(copies ? "copy" : "move", {
            "sources": sent,
            "dest": dir
        }, job => {
            root.selectResults(job, dir, false);
            if (then)
                then(job);
        });
    }

    function canWrite() {
        return !folder.isVirtual && folder.path.startsWith("/") && !folder.isPacked;
    }
}
