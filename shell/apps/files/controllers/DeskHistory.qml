// The Desk's navigation: the folder on screen, back and forward history, reloads and what to select after them.
import QtQuick
import qs.apps.files
import qs.apps.files.browser
import qs.apps.files.controllers.history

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

    // Reloads on disk and Drive changes, the steps back, forward and up,
    // and the selection a new listing applies live in their own
    // controllers; the Desk calls them here.
    readonly property DeskWatch watch: DeskWatch {
        history: root
    }
    readonly property DeskSteps steps: DeskSteps {
        history: root
    }
    readonly property DeskReveal reveal: DeskReveal {
        history: root
    }

    function goBack() {
        steps.goBack();
    }

    function goForward() {
        steps.goForward();
    }

    function goUp() {
        steps.goUp();
    }

    function show(request) {
        reveal.show(request);
    }

    function showInFolder(path) {
        reveal.showInFolder(path);
    }

    function reloadSelecting(paths, renaming) {
        reveal.reloadSelecting(paths, renaming);
    }

    function folderLoaded(reload) {
        reveal.folderLoaded(reload);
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
            toast(qsTrId("files.deskHistory.openingThePackedBackups"));
        Files.drive.mountPacked(remote, (ok, result) => {
            if (ok)
                root.navigate(pathIn(result));
            else
                root.toast(qsTrId("files.deskHistory.couldNotOpenThePacked").arg(result));
        });
    }

    // The folder on screen as the core names it: a Drive path typed with
    // doubled or trailing slashes has none there.
    function corePath() {
        const path = folder.path;
        return folder.isDrive ? path.replace(/\/+/g, "/").replace(/\/$/, "") : path;
    }

    // Reloads the folder; a packed one once its mount is up again (it
    // stops 10 minutes after the Desk last showed it).
    function refresh() {
        savedScroll = scroller ? scroller.contentY - scroller.originY : 0;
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
}
