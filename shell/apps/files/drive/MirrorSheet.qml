pragma ComponentBehavior: Bound

// Before Mirror removes anything from Drive: the dry run's counts, the first removals, and where they go.
import QtQuick
import qs.apps.files
import qs.apps.files.drive.mirror
import qs.apps.files.sheets
import qs.apps.files.widgets
import qs.services.state
import qs.ui
import "../core/drive-words.js" as Words

// check(backup, always, then, failed) dry runs `backup` (an id'd backup
// or a draft) and shows what Mirror would do; `then` runs on confirm.
// Without `always` it asks only when the run would remove something, and
// runs `then` straight away otherwise. A dry run that fails goes to
// `failed(text)` when given, else to a toast.
Sheet {
    id: sheet

    property var backup: null
    property var plan: null
    property var then: null
    readonly property string name: backup ? Files.baseName(backup.source) : ""
    readonly property string label: backup ? Files.drive.labelOf(backup.remote) : ""
    // The folder in Drive: a new backup's draft leaves it to the core,
    // whose dry run names it.
    readonly property string dest: plan && plan.dest ? plan.dest : (backup && backup.dest ? backup.dest : qsTr("the folder in Drive"))
    readonly property int removes: plan ? plan["delete"] : 0
    readonly property var shown: plan ? (plan.deletes || []).slice(0, 5) : []

    signal toast(string text)

    function check(newBackup, always, callback, failed) {
        backup = newBackup;
        plan = null;
        then = callback;
        if (always)
            open = true;
        Files.drive.plan(newBackup.id ? newBackup.id : newBackup, (ok, result) => {
            if (sheet.backup !== newBackup)
                return;
            if (!ok) {
                const text = Words.say(qsTr("Could not check %1: %2"), [newBackup.dest || qsTr("the folder in Drive"), result]);
                sheet.open = false;
                if (failed)
                    failed(text);
                else
                    sheet.toast(text);
            } else if (always || result["delete"] > 0) {
                sheet.plan = result;
                sheet.open = true;
            } else {
                sheet.confirm();
            }
        });
    }

    function confirm() {
        const callback = then;
        open = false;
        then = null;
        if (callback)
            callback();
    }

    cardWidth: 480
    onDismissed: open = false
    onAccepted: if (plan)
        confirm()

    SheetHead {
        glyph: FileIcons.trash
        danger: sheet.removes > 0
        title: !sheet.plan ? qsTr("Checking %1\u2026").arg(sheet.dest) : (sheet.removes > 0 ? Words.say(qsTr("Remove %1 from %2?"), [Words.files(sheet.removes), sheet.label]) : qsTr("Make Drive match %1?").arg(sheet.name))
        sub: !sheet.plan ? qsTr("A dry run, nothing changes yet") : (sheet.removes > 0 ? Words.say(qsTr("%1 has them, %2 does not"), [sheet.dest, sheet.name]) : qsTr("Nothing in Drive would be removed now"))
        about: sheet.backup ? sheet.backup.source : ""
    }

    Row {
        id: counts

        width: parent.width
        spacing: 10
        visible: sheet.plan !== null

        MirrorCount {
            number: Words.number(sheet.plan ? sheet.plan.copy : 0)
            text: qsTr("to upload, %1").arg(Files.formatSize(sheet.plan ? sheet.plan.copyBytes : 0))
        }
        MirrorCount {
            number: Words.number(sheet.removes)
            text: qsTr("to remove from Drive")
            danger: sheet.removes > 0
        }
        MirrorCount {
            number: Words.number(sheet.plan ? sheet.plan.unchanged : 0)
            text: qsTr("unchanged")
        }
    }

    MirrorRemovals {
        width: parent.width
        shown: sheet.shown
        removes: sheet.removes
    }

    MirrorKept {
        width: parent.width
        visible: sheet.plan !== null
    }

    MirrorLine {
        visible: sheet.plan !== null && sheet.backup.daily !== ""
        text: qsTr("Each night after this, if a backup would remove more than 50 files, it stops and asks you in the %1 folder.").arg(sheet.name)
    }

    Item {
        width: parent.width
        height: 42

        Row {
            anchors.right: parent.right
            anchors.bottom: parent.bottom
            spacing: 8

            DeskButton {
                text: qsTr("Cancel")
                onClicked: sheet.open = false
            }
            DeskButton {
                text: qsTr("Make it match")
                primary: true
                danger: sheet.removes > 0
                available: sheet.plan !== null
                onClicked: sheet.confirm()
            }
        }
    }
}
