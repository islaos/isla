pragma ComponentBehavior: Bound

// Before Mirror removes anything from Drive: the dry run's counts, the first removals, and where they go.
import QtQuick
import qs.apps.files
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
    readonly property string dest: plan && plan.dest ? plan.dest : (backup && backup.dest ? backup.dest : "the folder in Drive")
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
                const text = "Could not check " + (newBackup.dest || "the folder in Drive") + ": " + result;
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

    component Count: Rectangle {
        id: box

        property string number
        property string text
        property bool danger: false

        width: parent ? (parent.width - 20) / 3 : 0
        height: 58
        radius: 12
        color: Theme.fill

        Column {
            x: 12
            anchors.verticalCenter: parent.verticalCenter
            spacing: 4

            Text {
                text: box.number
                font.family: Theme.font
                font.pixelSize: Theme.fs(16)
                font.weight: Font.Bold
                color: box.danger ? Theme.danger : Theme.ink
                renderType: Theme.textRendering
            }
            Text {
                text: box.text
                font.family: Theme.font
                font.pixelSize: Theme.fs(12)
                color: Theme.inkDim
                renderType: Theme.textRendering
            }
        }
    }

    component Line: Text {
        width: parent.width
        wrapMode: Text.Wrap
        font.family: Theme.font
        font.pixelSize: Theme.fs(13)
        color: Theme.inkDim
        renderType: Theme.textRendering
    }

    SheetHead {
        glyph: FileIcons.trash
        danger: sheet.removes > 0
        title: !sheet.plan ? "Checking " + sheet.dest + "\u2026" : (sheet.removes > 0 ? "Remove " + Words.count(sheet.removes, "file", "files") + " from " + sheet.label + "?" : "Make Drive match " + sheet.name + "?")
        sub: !sheet.plan ? "A dry run, nothing changes yet" : (sheet.removes > 0 ? sheet.dest + " has them, " + sheet.name + " does not" : "Nothing in Drive would be removed now")
        about: sheet.backup ? sheet.backup.source : ""
    }

    Row {
        id: counts

        width: parent.width
        spacing: 10
        visible: sheet.plan !== null

        Count {
            number: Words.number(sheet.plan ? sheet.plan.copy : 0)
            text: "to upload, " + Files.formatSize(sheet.plan ? sheet.plan.copyBytes : 0)
        }
        Count {
            number: Words.number(sheet.removes)
            text: "to remove from Drive"
            danger: sheet.removes > 0
        }
        Count {
            number: Words.number(sheet.plan ? sheet.plan.unchanged : 0)
            text: "unchanged"
        }
    }

    Rectangle {
        width: parent.width
        height: removals.implicitHeight + 16
        radius: 12
        color: Theme.fill
        visible: sheet.shown.length > 0

        Column {
            id: removals

            x: 14
            y: 8
            width: parent.width - 28

            Repeater {
                model: sheet.shown

                Text {
                    required property string modelData
                    readonly property int cut: modelData.lastIndexOf("/") + 1

                    width: removals.width
                    height: 29
                    verticalAlignment: Text.AlignVCenter
                    text: "<font color=\"" + Theme.inkDim + "\">" + Words.escape(modelData.slice(0, cut)) + "</font>" + Words.escape(modelData.slice(cut))
                    textFormat: Text.StyledText
                    elide: Text.ElideMiddle
                    font.family: Theme.font
                    font.pixelSize: Theme.fs(13)
                    color: Theme.ink
                    renderType: Theme.textRendering
                }
            }
            Line {
                height: 26
                verticalAlignment: Text.AlignVCenter
                visible: sheet.removes > sheet.shown.length
                text: "and " + (sheet.removes - sheet.shown.length) + " more"
            }
        }
    }

    Row {
        width: parent.width
        spacing: 10
        visible: sheet.plan !== null

        Glyph {
            text: FileIcons.check
            size: 16
            color: Theme.accent
        }
        Column {
            width: parent.width - 26
            spacing: 2

            Text {
                text: "Removed files go to Older versions/" + Qt.formatDate(new Date(), "yyyy-MM-dd")
                font.family: Theme.font
                font.pixelSize: Theme.fs(13)
                color: Theme.ink
                renderType: Theme.textRendering
            }
            Line {
                font.pixelSize: Theme.fs(12)
                text: "Changed files are kept there too."
            }
        }
    }

    Line {
        visible: sheet.plan !== null && sheet.backup.daily !== ""
        text: "Each night after this, if a backup would remove more than 50 files, it stops and asks you in the " + sheet.name + " folder."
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
                text: "Make it match"
                primary: true
                danger: sheet.removes > 0
                available: sheet.plan !== null
                onClicked: sheet.confirm()
            }
        }
    }
}
