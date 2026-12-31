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
        const what = paths.length === 1 ? "\u201c" + Files.baseName(paths[0]) + "\u201d" : qsTrId("files.deskOpsFiles.nItemS", paths.length);
        confirm.ask(qsTrId("files.deskOpsFiles.deleteForever").arg(what), qsTrId("files.deskOpsFiles.thisCannotBeUndone"), qsTrId("files.deskOpsFiles.delete"), () => follow("delete", {
                "paths": paths
            }), paths.length === 1 ? paths[0] : "");
    }

    function emptyTrash() {
        if (picking)
            return;
        const count = Files.trashCount;
        const body = count > 0 ? qsTrId("files.deskOpsFiles.nItemSWillBe", count) : qsTrId("files.deskOpsFiles.everythingInTheTrashWill");
        confirm.ask(qsTrId("files.deskOpsFiles.emptyTheTrash"), body, qsTrId("files.deskOpsFiles.emptyTrash"), () => follow("emptyTrash", {}));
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
        toast(cut ? qsTrId("files.deskOpsFiles.cutNItemS", paths.length) : qsTrId("files.deskOpsFiles.copiedNItemS", paths.length));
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
        toast(paths.length === 1 ? qsTrId("files.deskOpsFiles.copiedThePath") : qsTrId("files.deskOpsFiles.copiedNPathS", paths.length));
    }

    function isCut(path) {
        return Files.clip.cut && Files.clip.paths.indexOf(path) >= 0;
    }
}
