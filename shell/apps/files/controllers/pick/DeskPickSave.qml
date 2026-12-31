// The save name of a Desk pick: the name field, what is wrong with a name, saving over a file.
import QtQuick
import qs.apps.files

// `pick` is the DeskPick it belongs to (spec, folder, history, confirm,
// nameField, error and the answer).
QtObject {
    id: root

    required property var pick
    // The file whose name the save field took last.
    property string namedPath: ""

    // A file chosen in a save lends its name to the field.
    readonly property Connections lend: Connections {
        target: root.pick.selection

        function onPathsChanged() {
            if (!root.pick.save)
                return;
            const chosen = root.pick.selection.entries();
            if (chosen.length === 1 && !chosen[0].dir && chosen[0].path !== root.namedPath) {
                root.namedPath = chosen[0].path;
                root.setName(chosen[0].name, false);
            }
        }
    }

    // The save name, the part before the extension selected.
    function setName(name, focus) {
        const field = pick.nameField;
        field.text = name;
        const dot = name.lastIndexOf(".");
        field.select(0, dot > 0 ? dot : name.length);
        if (focus)
            field.forceActiveFocus();
    }

    // A key typed on the listing during a save goes to the name.
    function typeName(text) {
        const field = pick.nameField;
        field.forceActiveFocus();
        if (field.selectedText !== "")
            field.remove(field.selectionStart, field.selectionEnd);
        field.insert(field.cursorPosition, text);
    }

    // What is wrong with `name` as a file to save here, "" when nothing.
    function nameProblem(name) {
        if (name === "")
            return qsTrId("files.deskPickSave.typeAName");
        if (name.indexOf("/") >= 0)
            return qsTrId("files.deskPickSave.aNameCannotContain");
        if (name === "." || name === "..")
            return qsTrId("files.deskPickSave.notAValidName");
        return pick.canWrite() ? "" : qsTrId("files.deskPickSave.chooseAFolderToSave");
    }

    // Saves as `text` in this folder: a bad name is refused in the bar,
    // a folder's name enters it, an existing file asks first. An error
    // stays until the name is edited.
    function saveAs(text) {
        const asked = pick.spec;
        const name = text.trim();
        const problem = nameProblem(name);
        if (problem !== "")
            pick.error = problem;
        if (pick.error !== "") {
            pick.nameField.forceActiveFocus();
            return;
        }
        const dir = pick.folder.path;
        const target = (dir === "/" ? "" : dir) + "/" + name;
        Files.request("stat", {
            "path": target
        }, (ok, result) => {
            if (root.pick.spec !== asked)
                return;
            if (!ok) {
                root.pick.finish([target]);
            } else if (result.dir) {
                root.pick.history.navigate(target);
                root.setName(asked.name, true);
            } else {
                root.pick.confirm.ask(qsTrId("files.deskPickSave.replace").arg(name), qsTrId("files.deskPickSave.aFileWithThisName").arg(Files.baseName(dir)), qsTrId("files.deskPickSave.replace2"), () => root.pick.finish([target]), target);
            }
        });
    }
}
