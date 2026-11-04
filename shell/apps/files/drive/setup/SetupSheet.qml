pragma ComponentBehavior: Bound

// Setting up or changing a folder's backup: the account, the folder in Drive, Copy, Mirror or Packed, and when.
import QtQuick
import qs.apps.files
import qs.apps.files.drive
import qs.apps.files.sheets
import qs.apps.files.widgets
import qs.services.state
import "../../core/drive-words.js" as Words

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
    readonly property string packedDest: "Backup/Packed"
    // `du` of the folder: {size, files}, or null while measuring.
    property var size: null
    // Whether `dest` already exists in the account: true, false, or null.
    property var exists: null
    property string error: ""
    property bool saving: false
    readonly property string name: Files.baseName(source)
    readonly property string label: Files.drive.labelOf(remote)

    component FieldLabel: Text {
        font.family: Theme.font
        font.pixelSize: Theme.fs(12)
        color: Theme.inkDim
        renderType: Theme.textRendering
    }

    function start(path) {
        const usable = Files.drive.accounts.find(p => p.state !== "signedOut") || Files.drive.accounts[0];
        fill({
            "id": "",
            "source": path,
            "remote": usable ? usable.device : "",
            "dest": Files.drive.defaultDest(path),
            "mode": "copy",
            "daily": "03:00"
        });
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
        size = null;
        open = true;
        Files.request("du", {
            "path": source
        }, (ok, result) => {
            if (ok && sheet.source === backup.source)
                sheet.size = result;
        });
        look();
    }

    // Asks whether the folder in Drive is there already.
    function look() {
        exists = null;
        const path = "drive:" + remote + "/" + dest;
        Files.request("list", {
            "path": path,
            "hidden": false,
            "page": 1
        }, ok => {
            if (path === "drive:" + sheet.remote + "/" + sheet.dest)
                sheet.exists = ok;
        });
    }

    function change() {
        picker.pick(remote, Files.parentOf("/" + dest).slice(1), "Put " + name + " here", (pickedRemote, dir) => {
            sheet.remote = pickedRemote;
            sheet.dest = (dir ? dir + "/" : "") + sheet.name;
            sheet.picked = true;
            sheet.look();
        });
    }

    // A backup leaving Packed gets a folder of its own again (Packed's
    // `dest` is the account's repository).
    function choose(next) {
        if (next !== "packed" && dest === packedDest) {
            dest = Files.drive.defaultDest(source);
            picked = true;
            look();
        }
        mode = next;
    }

    function submit() {
        if (remote === "" || saving)
            return;
        const draft = {
            "source": source,
            "remote": remote,
            "dest": mode === "packed" ? packedDest : (backupId || picked ? dest : ""),
            "mode": mode,
            "daily": daily
        };
        if (backupId)
            draft.id = backupId;
        error = "";
        if (mode === "mirror" && wasMode !== "mirror") {
            open = false;
            mirror.check(draft, true, () => sheet.persist(draft), text => sheet.fail(text));
        } else {
            persist(draft);
        }
    }

    function persist(draft) {
        saving = true;
        Files.drive.save(draft, (ok, saved) => {
            sheet.saving = false;
            if (!ok) {
                sheet.fail("Could not save the backup: " + saved);
                return;
            }
            sheet.open = false;
            if (!draft.id)
                Files.drive.run(saved.id);
        });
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
    onAccepted: submit()

    SheetHead {
        glyph: FileIcons.backup
        title: "Back up " + sheet.name
        sub: sheet.size ? Words.count(sheet.size.files, "file", "files") + ", " + Files.formatSize(sheet.size.size) : "Measuring\u2026"
        about: sheet.source
    }

    FieldLabel {
        text: "Google account"
    }
    Flow {
        id: accountFlow

        width: parent.width
        spacing: 10

        Repeater {
            model: Files.drive.accounts

            AccountCard {
                required property var modelData

                width: (accountFlow.width - 10) / 2
                place: modelData
                need: sheet.size ? sheet.size.size : 0
                selected: sheet.remote === modelData.device
                onClicked: {
                    sheet.remote = modelData.device;
                    sheet.look();
                }
            }
        }
    }

    FieldLabel {
        visible: sheet.mode !== "packed"
        text: "Folder in Drive"
    }
    DestBox {
        width: parent.width
        visible: sheet.mode !== "packed"
        dest: sheet.dest
        note: sheet.exists === null ? "" : (sheet.exists ? "Already in " : "New in ") + sheet.label
        changeable: sheet.remote !== ""
        onChange: sheet.change()
    }

    FieldLabel {
        text: "Keep"
    }
    ModeRow {
        width: parent.width
        mode: sheet.mode
        name: sheet.name
        onChosen: next => sheet.choose(next)
    }

    FieldLabel {
        text: "When"
    }
    Row {
        spacing: 8

        WhenChip {
            glyph: FileIcons.calendarClock
            text: "Every day at " + (sheet.daily || "03:00")
            selected: sheet.daily !== ""
            onClicked: sheet.daily = sheet.daily || "03:00"
        }
        WhenChip {
            text: "Only when I ask"
            selected: sheet.daily === ""
            onClicked: sheet.daily = ""
        }
    }

    Text {
        width: parent.width
        visible: sheet.error !== ""
        text: sheet.error
        wrapMode: Text.Wrap
        font.family: Theme.font
        font.pixelSize: Theme.fs(13)
        color: Theme.danger
        renderType: Theme.textRendering
    }

    Item {
        width: parent.width
        height: 42

        Row {
            anchors.right: parent.right
            anchors.bottom: parent.bottom
            spacing: 8

            DeskButton {
                text: "Cancel"
                onClicked: sheet.open = false
            }
            DeskButton {
                text: sheet.backupId ? "Save" : "Back up " + sheet.name
                primary: true
                available: sheet.remote !== "" && !sheet.saving
                onClicked: sheet.submit()
            }
        }
    }
}
