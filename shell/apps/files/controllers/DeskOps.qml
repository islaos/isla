// The Desk's file operations through the core: copy, move, trash, delete, paste, new, archives, shelf, eject.
import QtQuick
import qs.apps.files
import qs.apps.files.browser
import qs.apps.files.sheets
import "../cloud/drive-paths.js" as DrivePaths

QtObject {
    id: root

    required property FolderModel folder
    required property DeskSelection selection
    required property DeskHistory history
    required property ConfirmSheet confirm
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

    function trash(given) {
        const paths = editable(given);
        if (picking || paths.length === 0)
            return;
        if (folder.isTrash) {
            deleteForever(paths);
            return;
        }
        follow("trash", {
            "paths": paths
        });
    }

    function deleteForever(given) {
        const paths = editable(given);
        if (picking || paths.length === 0)
            return;
        const what = paths.length === 1 ? "\u201c" + Files.baseName(paths[0]) + "\u201d" : paths.length + " items";
        confirm.ask("Delete " + what + " forever?", "This cannot be undone.", "Delete", () => root.follow("delete", {
                "paths": paths
            }), paths.length === 1 ? paths[0] : "");
    }

    function emptyTrash() {
        if (picking)
            return;
        const count = Files.trashCount;
        confirm.ask("Empty the Trash?", (count > 0 ? count + (count === 1 ? " item" : " items") : "Everything in the Trash") + " will be deleted forever. This cannot be undone.", "Empty Trash", () => root.follow("emptyTrash", {}));
    }

    function restore(paths) {
        if (paths.length)
            follow("restore", {
                "paths": paths
            });
    }

    function copySelection(cut) {
        const paths = cut ? editable(selection.selectedPaths()) : local(selection.selectedPaths());
        if (paths.length === 0)
            return;
        Files.setClip(paths, cut);
        toast((cut ? "Cut " : "Copied ") + paths.length + (paths.length === 1 ? " item" : " items"));
    }

    function paste(dir) {
        const clip = Files.clip;
        const target = dir || folder.path;
        if (clip.paths.length === 0 || !target.startsWith("/"))
            return;
        transfer(clip.paths, target, !clip.cut);
        // A cut pastes once; the files are gone from where they were.
        if (clip.cut)
            Files.clip = {
                "paths": [],
                "cut": false
            };
    }

    function copyPaths(paths) {
        Files.request("copyText", {
            "text": paths.join("\n")
        });
        toast(paths.length === 1 ? "Copied the path" : "Copied " + paths.length + " paths");
    }

    function isCut(path) {
        return Files.clip.cut && Files.clip.paths.indexOf(path) >= 0;
    }

    function canWrite() {
        return !folder.isVirtual && folder.path.startsWith("/") && !folder.isPacked;
    }

    // New folder works here: a local folder that takes writes, or a Drive
    // folder that listed.
    function canMakeFolder() {
        return folder.isDrive ? folder.error === "" && !folder.loading : canWrite();
    }

    function newFolder() {
        if (folder.isDrive)
            create("driveMkdir", "New folder");
        else
            create("mkdir", "New folder");
    }

    function newFile() {
        create("newFile", "Untitled");
    }

    // Makes `name` here with `cmd`, then selects it and starts renaming
    // (Drive folders are only selected: they take no rename).
    function create(cmd, name) {
        const drive = cmd === "driveMkdir";
        if (drive ? !canMakeFolder() : !canWrite())
            return;
        Files.request(cmd, {
            "dir": folder.path,
            "name": name
        }, (ok, result) => {
            if (!ok) {
                root.toast(String(result));
                return;
            }
            root.history.reloadSelecting([result.path], !drive);
        });
    }

    // Unpacks next to each archive (`smart` or `folder`, PROTOCOL.md
    // "Archives"); what it made gets selected if it is on screen.
    function extract(paths, mode) {
        if (paths.length === 0)
            return;
        follow("extract", {
            "paths": paths,
            "mode": mode
        }, job => {
            if (job.results && job.results.length)
                root.selectResults(job, Files.parentOf(job.results[0]), false);
        });
    }

    // Packs `paths` into this folder (zip or tar.gz), then selects the
    // archive and starts renaming it like New folder.
    function compress(paths, format) {
        const dir = folder.path;
        if (paths.length === 0 || !canWrite())
            return;
        follow("compress", {
            "paths": paths,
            "dest": dir,
            "format": format
        }, job => root.selectResults(job, dir, true));
    }

    function addToShelf(given) {
        const paths = local(given);
        if (paths.length === 0)
            return;
        Files.shelfAdd(paths);
        toast("Added " + paths.length + (paths.length === 1 ? " item" : " items") + " to the shelf");
    }

    // Adds the folder at `path` to the sidebar (the GTK bookmarks), or
    // takes it off; the sidebar follows through `placesChanged`.
    function setBookmark(path, add) {
        Files.request(add ? "addBookmark" : "removeBookmark", {
            "path": path
        }, (ok, result) => {
            if (!ok)
                root.toast((add ? "Could not add to the sidebar: " : "Could not remove from the sidebar: ") + result);
        });
    }

    // Moves (or copies) everything on the shelf here; moved files leave
    // the shelf once the job is done.
    function dropShelf(copy) {
        const paths = Files.shelf.map(item => item.path);
        if (paths.length === 0 || !canWrite())
            return;
        transfer(paths, folder.path, copy, job => {
            if (!copy && job.state === "done")
                Files.shelfRemove(paths);
        });
    }

    function eject(place) {
        if (folder.path === place.path || folder.path.startsWith(place.path + "/"))
            history.navigate(Files.home);
        Files.request("unmount", {
            "device": place.device,
            "eject": true
        }, (ok, result) => {
            root.toast(ok ? place.name + " can be removed" : "Could not eject " + place.name + ": " + result);
        });
    }
}
