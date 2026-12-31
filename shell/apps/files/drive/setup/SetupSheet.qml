pragma ComponentBehavior: Bound

// Setting up or changing a folder's backup: the account, the folder in Drive, Copy, Mirror or Packed, and when.
import QtQuick
import qs.apps.files
import qs.apps.files.drive
import qs.apps.files.drive.setup.fields
import qs.apps.files.sheets
import "../../core/drive-words.js" as Words
import "setup-draft.js" as Draft

// start(path) sets up a new backup of the local folder at `path` (saved,
// then run once); edit(backup) changes one. Turning Mirror on shows the
// dry run first (`mirror`); Change picks the folder in Drive (`picker`).
// A new backup left on the default folder sends no `dest`, so the core
// picks one no other backup uses; Packed has no folder to pick (its
// `dest` is always the account's repository) and never shows the dry run.
// Saving stays in the sheet until the core answers, and its error shows
// here.
Sheet {
    id: sheet

    required property var mirror
    required property var picker

    // The backup being changed, or "" for a new one.
    property string backupId: ""
    property string source: ""
    property string remote: ""
    property string dest: ""
    // Whether the user picked `dest`; a new backup otherwise lets the core
    // choose it.
    property bool picked: false
    property string mode: "copy"
    property string daily: "03:00"
    property string wasMode: ""
    readonly property string packedDest: "Backup/Packed" // i18n: not text
    property string error: ""
    property bool saving: false
    readonly property string name: Files.baseName(source)
    readonly property string label: Files.drive.labelOf(remote)

    function start(path) {
        fill(Draft.fresh(path, Files.drive.accounts, Files.drive.defaultDest(path)));
    }

    function edit(backup) {
        fill(backup);
    }

    function fill(backup) {
        backupId = backup.id;
        source = backup.source;
        remote = backup.remote;
        dest = backup.dest;
        picked = false;
        error = "";
        saving = false;
        mode = backup.mode;
        daily = backup.daily;
        wasMode = backup.id ? backup.mode : "";
        open = true;
        probe.measure();
        probe.look();
    }

    // Opens the sheet again with `text`, as it was when submitted.
    function fail(text) {
        error = text;
        open = true;
    }

    // Wide enough for the three Keep cards side by side on the smallest
    // Desk (884 wide): each about 250, its words in three or four lines.
    cardWidth: 800
    onDismissed: open = false
    onAccepted: actions.submit()

    SetupProbe {
        id: probe

        source: sheet.source
        remote: sheet.remote
        dest: sheet.dest
    }

    SetupActions {
        id: actions

        sheet: sheet
        probe: probe
    }

    SheetHead {
        glyph: FileIcons.backup
        title: qsTrId("files.setupSheet.backUp").arg(sheet.name)
        sub: probe.size ? Words.files(probe.size.files) + ", " + Files.formatSize(probe.size.size) : qsTrId("files.setupSheet.measuring")
        about: sheet.source
    }

    FieldLabel {
        text: qsTrId("files.setupSheet.googleAccount")
    }
    AccountFlow {
        width: parent.width
        remote: sheet.remote
        need: probe.size ? probe.size.size : 0
        onChosen: device => actions.account(device)
    }

    FieldLabel {
        visible: sheet.mode !== "packed"
        text: qsTrId("files.setupSheet.folderInDrive")
    }
    DestBox {
        width: parent.width
        visible: sheet.mode !== "packed"
        dest: sheet.dest
        note: probe.exists === null ? "" : (probe.exists ? qsTrId("files.setupSheet.alreadyIn") : qsTrId("files.setupSheet.newIn")).arg(sheet.label)
        changeable: sheet.remote !== ""
        onChange: actions.change()
    }

    FieldLabel {
        text: qsTrId("files.setupSheet.keep")
    }
    ModeRow {
        width: parent.width
        mode: sheet.mode
        name: sheet.name
        onChosen: next => actions.choose(next)
    }

    FieldLabel {
        text: qsTrId("files.setupSheet.when")
    }
    WhenRow {
        daily: sheet.daily
        onChosen: value => sheet.daily = value
    }

    SetupError {
        width: parent.width
        text: sheet.error
    }

    SetupButtons {
        width: parent.width
        sheet: sheet
        onSave: actions.submit()
    }
}
