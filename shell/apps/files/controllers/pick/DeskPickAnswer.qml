// The answer of a Desk pick: what the bar's button and opening a file or folder mean.
import QtQuick

// `pick` is the DeskPick it belongs to (spec, folder, selection, history,
// save, folders, many, finish, toast, refocusWanted, setName, saveAs).
QtObject {
    id: root

    required property var pick

    // The bar's main button (Enter in the name field too).
    function accept() {
        if (!pick.picking)
            return;
        if (pick.save) {
            pick.saveAs(pick.nameField.text);
            return;
        }
        const chosen = pick.selection.entries();
        if (!pick.folders) {
            open(chosen);
            return;
        }
        if (pick.folder.isTrash)
            return;
        const dirs = chosen.filter(e => e.dir).map(e => e.path);
        if (dirs.length)
            pick.finish(pick.many ? dirs : dirs.slice(0, 1));
        else if (pick.folder.path.startsWith("/"))
            pick.finish([pick.folder.path]);
    }

    // Opening during a pick: files are the answer (a save takes the
    // name), a folder is entered, nothing chosen accepts what the bar
    // would.
    function open(entries) {
        if (pick.folder.isTrash) {
            pick.toast(qsTrId("files.deskPickAnswer.restoreItFromTheTrash"));
            return;
        }
        const files = pick.folders ? [] : entries.filter(e => e && !e.dir);
        const dir = entries.find(e => e && e.dir);
        if (files.length && pick.save) {
            pick.setName(files[0].name, false);
            pick.saveAs(files[0].name);
        } else if (files.length) {
            pick.finish((pick.many ? files : files.slice(0, 1)).map(e => e.path));
        } else if (dir) {
            pick.history.navigate(dir.path);
            // A save goes back to its name in the new folder.
            if (pick.save)
                pick.refocusWanted();
        } else if (entries.length === 0 && (pick.save || pick.folders)) {
            accept();
        }
    }
}
