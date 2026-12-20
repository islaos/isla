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
        Clipboard.copyText(Files.tilde(path), () => root.toast("Copied", false));
    }

    // A picture shown or refused (the button's and E's gate): a refused
    // one answers with the well's reason.
    function edit() {
        if (frame !== null && frame.canEdit)
            editor.start(frame.picture, path, screen);
    }

    // Files on the folder with the file selected; opening it closes this.
    function showInFiles() {
        if (entry !== null)
            Files.show("items", [path]);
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

    function drop(at) {
        const rest = entries.slice(0, at).concat(entries.slice(at + 1));
        if (rest.length === 0) {
            close();
            return;
        }
        publish(rest, Math.min(at, rest.length - 1));
        path = rest[index].path;
    }

    function putBack(item, at) {
        const i = Math.min(at, entries.length);
        publish(entries.slice(0, i).concat([item], entries.slice(i)), i);
        path = item.path;
    }

    ViewerFolder {
        id: folderList

        onLoaded: (list, at) => root.publish(list, at)
    }

    ViewerTrash {
        id: trash

        onMoved: (item, at) => {
            root.drop(at);
            root.toast("Moved to Trash", true);
        }
        onFailed: (item, at, error) => {
            if (root.screen === "" || Files.parentOf(item.path) !== root.folder)
                return;
            root.putBack(item, at);
            root.toast(error, false);
        }
        onRestored: (item, at) => {
            if (root.screen !== "" && Files.parentOf(item.path) === root.folder)
                root.putBack(item, at);
        }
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
