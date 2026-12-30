// Properties sheet for one file or folder: kind, size, location, dates, permissions, owner.
import QtQuick
import qs.apps.files
import "../quicklook/preview-labels.js" as Labels
import "../core/format.js" as Format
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

    readonly property var rows: {
        const i = info;
        if (!i)
            return [];
        const list = [];
        // In demo mode the places and the owner blur outside ~/Demo.
        const add = (label, value, personal) => {
            if (value !== undefined && value !== null && value !== "")
                list.push({
                    "label": label,
                    "value": String(value),
                    "veiled": veiled && !!personal
                });
        };
        add(qsTr("Kind"), i.dir ? qsTr("Folder") : Labels.kindName(i.kind) + (i.mime ? ", " + i.mime : ""));
        if (i.dir)
            add(qsTr("Size"), usage ? Files.formatSize(usage.size) + " (" + qsTr("%n file(s)", "", usage.files) + ", " + qsTr("%n folder(s)", "", usage.dirs) + ")" : qsTr("Counting\u2026"));
        else
            add(qsTr("Size"), Files.formatSize(i.size) + (i.size >= 1000 ? " (" + qsTr("%1 bytes").arg(i.size.toLocaleString(Qt.locale(qsTr("C", "locale code for byte counts")), "f", 0)) + ")" : ""));
        add(qsTr("Location"), Files.tilde(i.parent), true);
        if (i.origin)
            add(qsTr("Deleted from"), Files.tilde(Files.parentOf(i.origin)), true);
        if (i.link)
            add(qsTr("Link to"), i.target, true);
        add(qsTr("Modified"), Format.stamp(i.mtime));
        add(qsTr("Accessed"), Format.stamp(i.atime));
        add(qsTr("Created"), Format.stamp(i.btime));
        add(qsTr("Permissions"), i.mode);
        if (i.owner)
            add(qsTr("Owner"), i.group ? qsTr("%1, group %2").arg(i.owner).arg(i.group) : i.owner, true);
        return list;
    }

    cardWidth: 440
    onDismissed: open = false
    onAccepted: open = false

    PropertiesHeader {
        width: parent.width
        info: sheet.info
        veiled: sheet.veiled
    }

    Rectangle {
        width: parent.width
        height: 1
        color: Theme.fill
    }

    Repeater {
        model: sheet.rows

        PropertiesField {
            required property var modelData

            width: parent.width
            label: modelData.label
            value: modelData.value
            veiled: modelData.veiled
        }
    }

    Item {
        width: parent.width
        height: 38

        DeskButton {
            anchors.right: parent.right
            anchors.bottom: parent.bottom
            text: qsTr("Done")
            onClicked: sheet.open = false
        }
    }
}
