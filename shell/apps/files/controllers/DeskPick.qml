// A file pick on the Desk (Files.pick on this monitor): the folder it starts in, the save name, the answer.
import QtQuick
import qs.apps.files
import qs.apps.files.browser
import qs.apps.files.sheets
import "pick-spec.js" as PickSpec

// Picking turns the Desk into a file chooser, with a bar at the bottom
// (title, the name to save as, the filter, the answer) and the
// destructive actions off. When it ends, browsing comes back as it was.
QtObject {
    id: root

    required property string screen
    required property FolderModel folder
    required property DeskSelection selection
    required property DeskHistory history
    required property ConfirmSheet confirm
    // The save name field (PickBar's).
    property TextInput nameField: null

    readonly property var spec: Files.pick !== null && Files.pick.screen === screen ? Files.pick : null
    readonly property bool picking: spec !== null
    readonly property bool save: picking && spec.mode === "save"
    // Folders are the answer: directory opens and saveFiles.
    readonly property bool folders: picking && (spec.directory || spec.mode === "saveFiles")
    readonly property bool many: picking && spec.multiple
    // The filter chosen in the bar (an index into spec.filters, -1 for
    // all files) and what is wrong with the typed name, if anything.
    property int filter: -1
    property string error: ""
    // What the listing shows during the pick (null: everything).
    readonly property var listFilter: picking ? PickSpec.filterFor(spec, filter, folders) : null
    readonly property bool ready: {
        if (!picking)
            return false;
        if (save)
            return nameField !== null && nameField.text.trim() !== "" && canWrite();
        if (folder.isTrash)
            return false;
        if (folders)
            return folder.path.startsWith("/") || selection.entries().some(e => e.dir);
        return selection.count > 0;
    }
    readonly property string title: picking ? PickSpec.title(spec) : ""
    readonly property string acceptLabel: picking ? PickSpec.acceptLabel(spec) : ""
    readonly property string filterName: PickSpec.filterName(spec, filter)

    // The pick the view set itself up for, the browsing to return to after
    // it, and the file whose name the save field took last.
    property var started: null
    property var saved: null
    property string namedPath: ""

    signal toast(string text)
    // A pick came or changed on this monitor; the Desk sets up for it once
    // it is on screen.
    signal requested
    // A pick begins: what was open over the listing goes.
    signal began
    signal refocusWanted

    // Files another filter hides leave the selection (after the listing
    // has been filtered again).
    onFilterChanged: Qt.callLater(root.selection.dropHidden)
    onSpecChanged: {
        if (spec === null)
            leave();
        else
            requested();
    }

    // A file chosen in a save lends its name to the field.
    readonly property Connections lend: Connections {
        target: root.selection

        function onPathsChanged() {
            if (!root.save)
                return;
            const chosen = root.selection.entries();
            if (chosen.length === 1 && !chosen[0].dir && chosen[0].path !== root.namedPath) {
                root.namedPath = chosen[0].path;
                root.setName(chosen[0].name, false);
            }
        }
    }

    function canWrite() {
        return !folder.isVirtual && folder.path.startsWith("/") && !folder.isPacked;
    }

    // Starts the pick on screen, unless it is the one already set up.
    function begin() {
        if (started === spec)
            return false;
        if (started === null)
            saved = {
                "path": folder.path,
                "back": history.back,
                "forward": history.forward
            };
        started = spec;
        filter = spec.filter;
        error = "";
        namedPath = "";
        began();
        history.navigate(spec.folder);
        history.back = [];
        history.forward = [];
        if (save)
            setName(spec.name, true);
        refocusWanted();
        return true;
    }

    // The pick is over (answered, cancelled or dropped): back to where
    // browsing was.
    function leave() {
        if (started === null)
            return;
        started = null;
        error = "";
        confirm.open = false;
        const back = saved;
        saved = null;
        history.enter(back && back.path !== "" ? back.path : Files.home);
        history.back = back ? back.back : [];
        history.forward = back ? back.forward : [];
    }

    // The save name, the part before the extension selected.
    function setName(name, focus) {
        nameField.text = name;
        const dot = name.lastIndexOf(".");
        nameField.select(0, dot > 0 ? dot : name.length);
        if (focus)
            nameField.forceActiveFocus();
    }

    // A key typed on the listing during a save goes to the name.
    function typeName(text) {
        nameField.forceActiveFocus();
        if (nameField.selectedText !== "")
            nameField.remove(nameField.selectionStart, nameField.selectionEnd);
        nameField.insert(nameField.cursorPosition, text);
    }

    // The bar's main button (Enter in the name field too).
    function accept() {
        if (!picking)
            return;
        if (save) {
            saveAs(nameField.text);
            return;
        }
        const chosen = selection.entries();
        if (!folders) {
            open(chosen);
            return;
        }
        if (folder.isTrash)
            return;
        const dirs = chosen.filter(e => e.dir).map(e => e.path);
        if (dirs.length)
            finish(many ? dirs : dirs.slice(0, 1));
        else if (folder.path.startsWith("/"))
            finish([folder.path]);
    }

    // Opening during a pick: files are the answer (a save takes the
    // name), a folder is entered, nothing chosen accepts what the bar
    // would.
    function open(entries) {
        if (folder.isTrash) {
            toast("Restore it from the Trash first");
            return;
        }
        const files = folders ? [] : entries.filter(e => e && !e.dir);
        const dir = entries.find(e => e && e.dir);
        if (files.length && save) {
            setName(files[0].name, false);
            saveAs(files[0].name);
        } else if (files.length) {
            finish((many ? files : files.slice(0, 1)).map(e => e.path));
        } else if (dir) {
            history.navigate(dir.path);
            // A save goes back to its name in the new folder.
            if (save)
                refocusWanted();
        } else if (entries.length === 0 && (save || folders)) {
            accept();
        }
    }

    // What is wrong with `name` as a file to save here, "" when nothing.
    function nameProblem(name) {
        if (name === "")
            return "Type a name";
        if (name.indexOf("/") >= 0)
            return "A name cannot contain \u201c/\u201d";
        if (name === "." || name === "..")
            return "Not a valid name";
        return canWrite() ? "" : "Choose a folder to save in";
    }

    // Saves as `text` in this folder: a bad name is refused in the bar,
    // a folder's name enters it, an existing file asks first. An error
    // stays until the name is edited.
    function saveAs(text) {
        const asked = spec;
        const name = text.trim();
        const problem = nameProblem(name);
        if (problem !== "")
            error = problem;
        if (error !== "") {
            nameField.forceActiveFocus();
            return;
        }
        const dir = folder.path;
        const target = (dir === "/" ? "" : dir) + "/" + name;
        Files.request("stat", {
            "path": target
        }, (ok, result) => {
            if (root.spec !== asked)
                return;
            if (!ok) {
                root.finish([target]);
            } else if (result.dir) {
                root.history.navigate(target);
                root.setName(asked.name, true);
            } else {
                root.confirm.ask("Replace \u201c" + name + "\u201d?", "A file with this name already exists in \u201c" + Files.baseName(dir) + "\u201d. Replacing it overwrites what it holds.", "Replace", () => root.finish([target]), target);
            }
        });
    }

    function finish(paths) {
        Files.answerPick(paths, filter, folder.path);
    }

    function cancel() {
        Files.answerPick(null, filter);
    }
}
