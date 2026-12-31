// Isla Viewer's actions layer: closing, Copy, Edit in Annotate, Show in Isla Files, Move to Trash with Undo, and the folder, trash, edit and copy workers behind them.
import QtQuick
import qs.apps.files
import qs.services.clipboard
import qs.services.state
import "../media.js" as Media

// Over ViewerState. An Edit or Copy export on its way belongs to the file
// it was asked for, so a new path cancels both.
ViewerState {
    id: root

    onPathChanged: {
        editor.cancel();
        copier.cancel();
    }

    function show(p, target, files) {
        IslaState.closeApps("viewer");
        fromFiles = files === true;
        waiting = null;
        trash.forget();
        toastText = "";
        path = p;
        publish([Media.stub(p)], 0);
        leave(target);
        screen = target;
        folderList.load(p);
    }

    // Close by hand: back to the Files window that opened it, with the
    // file on screen selected, else just closed.
    function back() {
        const again = fromFiles && entry !== null;
        const shown = path;
        close();
        if (again)
            Files.show("items", [shown]);
    }

    function close() {
        fromFiles = false;
        folderList.cancel();
        editor.cancel();
        copier.cancel();
        waiting = null;
        leave("");
        screen = "";
    }

    // A picture as the player's PNG of it, a video as the file
    // (ViewerCopy); a toast says Copied, or why nothing was.
    function copy() {
        if (entry !== null)
            copier.copy(frame !== null ? frame.picture : null, path, video);
    }

    function copyPath() {
        Clipboard.copyText(Files.tilde(path), () => root.toast(qsTrId("viewer.viewerActions.copied"), false));
    }

    // A picture shown or refused (the button's and E's gate): a refused
    // one answers with the well's reason.
    function edit() {
        if (frame !== null && frame.canEdit)
            editor.start(frame.picture, path, screen);
    }

    // Files on the folder with the file selected; opening it closes this.
    function showInFiles() {
        if (entry === null)
            return;
        Files.show("items", [path]);
        // The desktop's file manager opens under the viewer's layer.
        if (Files.appOff)
            close();
    }

    function moveToTrash() {
        if (entry !== null)
            trash.trash(entry, index);
    }

    function undo() {
        if (toastUndo && toastText !== "") {
            toastText = "";
            trash.undo();
        }
    }

    ViewerFolder {
        id: folderList

        onLoaded: (list, at) => root.publish(list, at)
    }

    ViewerRemoval {
        id: trash

        viewer: root
    }

    ViewerEdit {
        id: editor

        onLeave: root.close()
        onRefused: words => root.toast(words, false)
    }

    ViewerCopy {
        id: copier

        onDone: words => root.toast(words, false)
    }
}
