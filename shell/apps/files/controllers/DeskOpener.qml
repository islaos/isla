// What opening does on the Desk: enter folders, unpack archives, hand files to apps, preview (Drive files only preview), answer a pick.
import QtQuick
import qs.apps.files
import qs.apps.files.browser
import qs.apps.viewer
import qs.services.state

QtObject {
    id: root

    required property FolderModel folder
    required property DeskSelection selection
    required property DeskHistory history
    required property DeskOps ops
    required property DeskPick pick

    signal toast(string text)
    // Quick Look on `files`, starting at `index`.
    signal previewWanted(var files, int index)
    signal propertiesWanted(var entry)

    function openIndex(i) {
        const e = folder.entries[i];
        if (pick.picking) {
            if (e)
                pick.open(pick.many && !e.dir && selection.isSelected(i) ? selection.entries() : [e]);
            return;
        }
        if (!e)
            return;
        // No app opens a Drive file: Enter previews it.
        if (e.dir && !folder.isTrash)
            enterDir(e);
        else if (folder.isDrive)
            previewAt(i);
        else if (folder.isTrash)
            propertiesWanted(e);
        else if (isArchive(e))
            ops.extract([e.path], "smart");
        else
            openPaths([e.path]);
    }

    // An account's packed backups (`packed` in a Drive listing) open
    // through their mount, at the backups.
    function enterDir(e) {
        if (e.packed && folder.isDrive)
            history.navigatePacked(folder.driveRemote, mount => mount + "/tags");
        else
            history.navigate(e.path);
    }

    // The selection, or the entry under the cursor when none.
    function chosen() {
        const entries = selection.entries();
        if (entries.length === 0 && selection.current >= 0 && folder.entries[selection.current])
            entries.push(folder.entries[selection.current]);
        return entries;
    }

    function openSelection() {
        const entries = chosen();
        if (pick.picking) {
            pick.open(entries);
            return;
        }
        if (entries.length === 0)
            return;
        if (folder.isTrash) {
            propertiesWanted(entries[0]);
            return;
        }
        if (folder.isDrive) {
            const dir = entries.find(e => e.dir);
            dir ? enterDir(dir) : previewSelection();
            return;
        }
        const dirs = entries.filter(e => e.dir);
        const files = entries.filter(e => !e.dir && !root.isArchive(e));
        const archives = entries.filter(e => !e.dir && root.isArchive(e));
        if (archives.length)
            ops.extract(archives.map(e => e.path), "smart");
        if (files.length)
            openPaths(files.map(e => e.path));
        else if (dirs.length && !archives.length)
            history.navigate(dirs[0].path);
    }

    // Archives Enter and double-click unpack instead of handing them to
    // another app (Open with still does that); in a packed backup, which
    // takes no writes, an app opens them.
    function isArchive(e) {
        return !e.dir && !folder.isPacked && /\.(zip|7z|rar|tar|tgz|tbz2?|txz|tzst|gz|bz2|xz|zst)$/i.test(e.name);
    }

    function openPaths(paths, app) {
        // Search results during a pick: files are the answer when picking
        // files, else they show in their folder.
        if (pick.picking) {
            if (pick.save || pick.folders || app)
                history.showInFolder(paths[0]);
            else
                pick.finish(pick.many ? paths : paths.slice(0, 1));
            return;
        }
        // A lone picture or video opens in the island Viewer, not the system app.
        if (!app && paths.length === 1 && Viewer.open(paths[0], IslaState.filesScreen, true) === "opened")
            return;
        const args = app ? {
            "paths": paths,
            "app": app
        } : {
            "paths": paths
        };
        Files.request("open", args, (ok, result) => ok || root.toast(qsTrId("files.deskOpener.couldNotOpen").arg(result)));
    }

    function preview(entries, index) {
        const files = entries.filter(e => e && !e.dir);
        if (files.length === 0)
            return;
        previewWanted(files, Math.max(0, Math.min(index, files.length - 1)));
    }

    // Quick Look shows the selected files, or every file in the folder
    // starting at the cursor when one or none is selected.
    function previewSelection() {
        const picked = selection.entries().filter(e => !e.dir);
        if (picked.length > 1) {
            const at = picked.findIndex(e => e.path === root.selection.currentPath);
            preview(picked, Math.max(0, at));
            return;
        }
        const files = folder.entries.filter(e => !e.dir);
        const path = picked.length === 1 ? picked[0].path : selection.currentPath;
        const at = files.findIndex(e => e.path === path);
        if (at >= 0)
            preview(files, at);
    }

    // Quick Look on every file in the folder, starting at entry `i`.
    function previewAt(i) {
        const files = folder.entries.filter(e => !e.dir);
        const at = files.indexOf(folder.entries[i]);
        if (at >= 0)
            preview(files, at);
    }
}
