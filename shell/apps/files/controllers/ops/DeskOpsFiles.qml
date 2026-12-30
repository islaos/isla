// The Desk's trash, delete and clipboard operations: trash, delete forever, restore, copy, cut, paste.
import QtQuick
import qs.apps.files

// Second layer of DeskOps: needs the jobs, `local`, `editable` and
// `transfer` of DeskOpsBase.
DeskOpsBase {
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
        const what = paths.length === 1 ? "\u201c" + Files.baseName(paths[0]) + "\u201d" : qsTr("%n item(s)", "", paths.length);
        confirm.ask(qsTr("Delete %1 forever?").arg(what), qsTr("This cannot be undone."), qsTr("Delete"), () => follow("delete", {
                "paths": paths
            }), paths.length === 1 ? paths[0] : "");
    }

    function emptyTrash() {
        if (picking)
            return;
        const count = Files.trashCount;
        const body = count > 0 ? qsTr("%n item(s) will be deleted forever. This cannot be undone.", "", count) : qsTr("Everything in the Trash will be deleted forever. This cannot be undone.");
        confirm.ask(qsTr("Empty the Trash?"), body, qsTr("Empty Trash"), () => follow("emptyTrash", {}));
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
        toast(cut ? qsTr("Cut %n item(s)", "", paths.length) : qsTr("Copied %n item(s)", "", paths.length));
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
        toast(paths.length === 1 ? qsTr("Copied the path") : qsTr("Copied %n path(s)", "", paths.length));
    }

    function isCut(path) {
        return Files.clip.cut && Files.clip.paths.indexOf(path) >= 0;
    }
}
