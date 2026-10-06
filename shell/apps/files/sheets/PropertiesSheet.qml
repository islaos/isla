// Properties sheet for one file or folder: kind, size, location, dates, permissions, owner.
import QtQuick
import qs.apps.files
import qs.apps.files.widgets
import qs.services.demo
import qs.services.state

// Properties of one file or folder from the core's `stat`: kind and MIME
// type, size (a folder's total comes from `du`, which can take a while and
// fills in when done), location, dates, permissions, owner, link target.
// In demo mode the name, the places and the owner blur outside ~/Demo.
Sheet {
    id: sheet

    property var info: null
    property var usage: null
    property string path: ""
    readonly property bool veiled: !!info && !Demo.reveals(info.origin || info.path)

    function show(entry) {
        path = entry.path;
        info = entry;
        usage = null;
        open = true;
        const asked = entry.path;
        Files.request("stat", {
            "path": asked
        }, (ok, result) => {
            // Keep the listing's extras (a trashed item's origin).
            if (ok && sheet.path === asked)
                sheet.info = Object.assign({}, entry, result);
        });
        if (entry.dir)
            Files.request("du", {
                "path": asked
            }, (ok, result) => {
                if (ok && sheet.path === asked)
                    sheet.usage = result;
            });
    }

    function stamp(seconds) {
        return seconds ? Qt.formatDateTime(new Date(seconds * 1000), "MMM d yyyy, hh:mm") : "";
    }

    readonly property var rows: {
        const i = info;
        if (!i)
            return [];
        const list = [];
        // In demo mode the places and the owner blur outside ~/Demo.
        const add = (label, value) => {
            if (value !== undefined && value !== null && value !== "")
                list.push({
                    "label": label,
                    "value": String(value),
                    "veiled": veiled && ["Location", "Deleted from", "Link to", "Owner"].includes(label)
                });
        };
        add("Kind", i.dir ? "Folder" : (i.kind.charAt(0).toUpperCase() + i.kind.slice(1)) + (i.mime ? ", " + i.mime : ""));
        if (i.dir)
            add("Size", usage ? Files.formatSize(usage.size) + " (" + usage.files + (usage.files === 1 ? " file, " : " files, ") + usage.dirs + (usage.dirs === 1 ? " folder)" : " folders)") : "Counting\u2026");
        else
            add("Size", Files.formatSize(i.size) + (i.size >= 1000 ? " (" + i.size.toLocaleString(Qt.locale("C"), "f", 0) + " bytes)" : ""));
        add("Location", Files.tilde(i.parent));
        if (i.origin)
            add("Deleted from", Files.tilde(Files.parentOf(i.origin)));
        if (i.link)
            add("Link to", i.target);
        add("Modified", stamp(i.mtime));
        add("Accessed", stamp(i.atime));
        add("Created", stamp(i.btime));
        add("Permissions", i.mode);
        if (i.owner)
            add("Owner", i.owner + (i.group ? ", group " + i.group : ""));
        return list;
    }

    cardWidth: 440
    onDismissed: open = false
    onAccepted: open = false

    Row {
        width: parent.width
        spacing: 14

        FileThumb {
            width: 56
            height: 56
            entry: sheet.info
        }
        Column {
            width: parent.width - 70
            anchors.verticalCenter: parent.verticalCenter
            spacing: 3

            Text {
                width: parent.width
                text: sheet.info ? sheet.info.name : ""
                wrapMode: Text.WrapAnywhere
                maximumLineCount: 2
                elide: Text.ElideRight
                font.family: Theme.font
                font.pixelSize: Theme.fs(16)
                font.weight: Font.Bold
                color: Theme.ink
                renderType: Theme.textRendering
                layer.enabled: sheet.veiled
                layer.effect: DemoBlur {}
            }
            Text {
                text: sheet.info && sheet.info.dir && sheet.info.items >= 0 ? sheet.info.items + (sheet.info.items === 1 ? " item" : " items") : ""
                visible: text !== ""
                font.family: Theme.font
                font.pixelSize: Theme.fs(12)
                color: Theme.inkDim
                renderType: Theme.textRendering
            }
        }
    }

    Rectangle {
        width: parent.width
        height: 1
        color: Theme.fill
    }

    Repeater {
        model: sheet.rows

        Row {
            id: field

            required property var modelData

            width: parent.width
            spacing: 12

            Text {
                width: 100
                text: field.modelData.label
                horizontalAlignment: Text.AlignRight
                font.family: Theme.font
                font.pixelSize: Theme.fs(12)
                color: Theme.inkFaint
                renderType: Theme.textRendering
            }
            TextEdit {
                width: parent.width - 112
                text: field.modelData.value
                readOnly: true
                selectByMouse: true
                wrapMode: TextEdit.WrapAnywhere
                font.family: Theme.font
                font.pixelSize: Theme.fs(12)
                color: Theme.ink
                selectionColor: Theme.accent
                selectedTextColor: Theme.inkOnAccent
                renderType: Theme.textRendering
                layer.enabled: field.modelData.veiled
                layer.effect: DemoBlur {}
            }
        }
    }

    Item {
        width: parent.width
        height: 38

        DeskButton {
            anchors.right: parent.right
            anchors.bottom: parent.bottom
            text: "Done"
            onClicked: sheet.open = false
        }
    }
}
