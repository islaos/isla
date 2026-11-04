// The Desk's navigation: the folder on screen, back and forward history, reloads and what to select after them.
import QtQuick
import qs.apps.files
import qs.apps.files.browser
import "../cloud/drive-paths.js" as DrivePaths

QtObject {
    id: root

    required property FolderModel folder
    required property DeskSelection selection
    required property DeskRename rename
    // The list or grid on screen, whose scroll a reload keeps.
    property Flickable scroller: null
    // Folder changes on disk reload the listing only while this is set.
    property bool watching: false

    // History of visited paths, newest last.
    property var back: []
    property var forward: []
    // The folder this view showed last, reopened on the next open.
    property string lastPath: ""
    // Paths to select (and maybe rename) when the next listing arrives,
    // after a new folder, a rename, a paste or "show in folder".
    property var pendingPaths: []
    property bool pendingRename: false
    property real savedScroll: 0
    // The packed path `enter` waits to list until its mount answers.
    property string mounting: ""
    // The folder on screen, "" while the Desk is not: a packed one keeps
    // its mount up (Files.drive.packed.visit).
    readonly property string shownPath: watching ? folder.path : ""

    // The folder is about to change: panels over the listing close.
    signal leaving
    // A `show` request asked for the properties of `entry`.
    signal propertiesWanted(var entry)
    signal toast(string text)

    onShownPathChanged: Files.drive.packed.visit(root, shownPath)
    Component.onDestruction: Files.drive.packed.visit(root, "")

    // A new listing starts at the top, as the views did when their model
    // was the entries; a reload puts the scroll back after (folderLoaded).
    readonly property Connections listingWatch: Connections {
        target: root.folder

        function onEntriesChanged() {
            if (root.scroller)
                root.scroller.contentY = root.scroller.originY;
        }
    }

    // Local folders change through `watch`; a Drive folder's change comes
    // unasked, when the core's background read of a listing it answered
    // from its cache finds it different. Both reload in place.
    readonly property Connections dirWatch: Connections {
        target: Files

        function onDirChanged(path) {
            if (path !== root.corePath() || !root.watching)
                return;
            // A reload with changes resets the views and would drop the
            // rename field; it waits for the edit to end.
            if (root.rename.path !== "")
                root.rename.stale = true;
            else
                root.refresh();
        }
    }

    // A Drive folder that failed (signed out, offline) reads again once
    // its account answers (after Reconnect, or back online).
    readonly property Connections driveWatch: Connections {
        target: Files

        function onPlacesChanged() {
            const place = root.folder.drivePlace;
            if (root.folder.driveError !== "" && place && place.state === "ok")
                root.refresh();
        }
    }

    function navigate(path) {
        if (!path)
            return;
        leaving();
        rename.path = "";
        if (path === folder.path) {
            refresh();
            return;
        }
        if (folder.path !== "") {
            back = back.concat([folder.path]).slice(-50);
            forward = [];
        }
        enter(path);
    }

    // Shows `path` without touching history. Only local folders are
    // watched; Recent and Trash reload when asked, and Drive folders also
    // when the core says they changed (dirWatch). A packed backup's folder
    // is listed once its account's mount is up (a version opens at the
    // backed up folder inside it).
    function enter(given) {
        const path = Files.drive.packed.entered(given);
        selection.reset();
        savedScroll = 0;
        mounting = "";
        if (Files.drive.packed.isPacked(path)) {
            mounting = path;
            Files.drive.mountPacked(Files.drive.packed.remoteOf(path), () => {
                if (root.mounting === path)
                    root.folder.load(path);
            });
        } else {
            folder.load(path);
        }
        if (path.startsWith("/")) {
            lastPath = path;
            Files.request("watch", {
                "paths": [path]
            });
        }
    }

    // Mounts `remote`'s packed backups (the first time takes a while),
    // then goes to `pathIn(mountPath)`.
    function navigatePacked(remote, pathIn) {
        if (!Files.drive.packed.mounted[remote])
            toast("Opening the packed backups\u2026");
        Files.drive.mountPacked(remote, (ok, result) => {
            if (ok)
                root.navigate(pathIn(result));
            else
                root.toast("Could not open the packed backups: " + result);
        });
    }

    // The folder on screen as the core names it: a Drive path typed with
    // doubled or trailing slashes has none there.
    function corePath() {
        const path = folder.path;
        return folder.isDrive ? path.replace(/\/+/g, "/").replace(/\/$/, "") : path;
    }

    function goBack() {
        if (back.length === 0)
            return;
        const path = back[back.length - 1];
        back = back.slice(0, -1);
        forward = forward.concat([folder.path]);
        leaving();
        enter(path);
    }

    function goForward() {
        if (forward.length === 0)
            return;
        const path = forward[forward.length - 1];
        forward = forward.slice(0, -1);
        back = back.concat([folder.path]);
        leaving();
        enter(path);
    }

    function goUp() {
        const path = folder.path;
        const up = folder.isDrive ? DrivePaths.parentOf(path) : (folder.isPacked ? Files.drive.packed.parentOf(path) : (path.startsWith("/") && path !== "/" ? Files.parentOf(path) : ""));
        if (up === "")
            return;
        pendingPaths = [path];
        navigate(up);
    }

    // Reloads the folder; a packed one once its mount is up again (it
    // stops 10 minutes after the Desk last showed it).
    function refresh() {
        savedScroll = scroller ? scroller.contentY : 0;
        const path = folder.path;
        if (!folder.isPacked) {
            folder.reload();
            return;
        }
        Files.drive.mountPacked(Files.drive.packed.remoteOf(path), () => {
            if (root.folder.path === path)
                root.folder.reload();
        });
    }

    // Applies a `show` request (Files.showing): "folders" opens the first
    // path; "items" opens the folder of the first with those in it
    // selected; "properties" adds its sheet.
    function show(request) {
        leaving();
        if (request.how === "folders") {
            navigate(request.paths[0]);
            return;
        }
        const dir = Files.parentOf(request.paths[0]);
        pendingPaths = request.paths.filter(p => Files.parentOf(p) === dir);
        navigate(dir);
        if (request.how === "properties")
            Files.request("stat", {
                "path": request.paths[0]
            }, (ok, result) => {
                if (ok)
                    root.propertiesWanted(result);
            });
    }

    function showInFolder(path) {
        pendingPaths = [path];
        navigate(Files.parentOf(path));
    }

    // Selects `paths` once a reload lists them (a job's results, a new
    // name), with a rename of the only one when `renaming`.
    function reloadSelecting(paths, renaming) {
        pendingPaths = paths;
        if (renaming)
            pendingRename = true;
        refresh();
    }

    // A listing arrived: keep (or apply pending) selection and scroll.
    function folderLoaded(reload) {
        // A new folder with nothing to select needs no index of its paths.
        if (!reload && !pendingPaths.length)
            return;
        const index = {};
        const entries = folder.entries;
        for (let i = 0; i < entries.length; i++)
            index[entries[i].path] = i;
        // Pending paths not there yet (the watcher may beat the reply)
        // keep waiting for the next listing.
        if (pendingPaths.length && selection.selectListed(pendingPaths, index)) {
            if (pendingRename && pendingPaths.length === 1)
                rename.path = pendingPaths[0];
            pendingPaths = [];
            pendingRename = false;
            return;
        }
        if (!reload)
            return;
        selection.keepListed(index);
        const target = savedScroll;
        Qt.callLater(() => {
            const v = root.scroller;
            if (v)
                v.contentY = Math.min(target, Math.max(0, v.contentHeight - v.height));
        });
    }
}
