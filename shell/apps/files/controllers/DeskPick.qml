// A file pick on the Desk (Files.pick on this monitor): the folder it starts in, the save name, the answer.
import QtQuick
import qs.apps.files
import qs.apps.files.browser
import qs.apps.files.sheets
import qs.apps.files.controllers.pick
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

    // The pick the view set itself up for and the browsing to return to after it.
    property var started: null
    property var saved: null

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
        saver.namedPath = "";
        began();
        history.navigate(spec.folder);
        history.back = [];
        history.forward = [];
        if (save)
            saver.setName(spec.name, true);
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

    // The save name and the answer live in their own controllers; the
    // Desk and the bar call them here.
    readonly property DeskPickSave saver: DeskPickSave {
        pick: root
    }
    readonly property DeskPickAnswer answerer: DeskPickAnswer {
        pick: root
    }

    function setName(name, focus) {
        return saver.setName(name, focus);
    }

    function typeName(text) {
        return saver.typeName(text);
    }

    function nameProblem(name) {
        return saver.nameProblem(name);
    }

    function saveAs(text) {
        return saver.saveAs(text);
    }

    function accept() {
        return answerer.accept();
    }

    function open(entries) {
        return answerer.open(entries);
    }

    function finish(paths) {
        Files.answerPick(paths, filter, folder.path);
    }

    function cancel() {
        Files.answerPick(null, filter);
    }
}
