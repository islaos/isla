// The Desk's creating operations: new folder, new file, extract and compress.
import QtQuick
import qs.apps.files

// Third layer of DeskOps: the new items get selected (and renamed) once listed.
DeskOpsFiles {
    // New folder works here: a local folder that takes writes, or a Drive
    // folder that listed.
    function canMakeFolder() {
        return folder.isDrive ? folder.error === "" && !folder.loading : canWrite();
    }

    function newFolder() {
        const name = "New folder"; // i18n: not text
        if (folder.isDrive)
            create("driveMkdir", name);
        else
            create("mkdir", name);
    }

    function newFile() {
        create("newFile", "Untitled"); // i18n: not text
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
                toast(String(result));
                return;
            }
            history.reloadSelecting([result.path], !drive);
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
                selectResults(job, Files.parentOf(job.results[0]), false);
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
        }, job => selectResults(job, dir, true));
    }
}
