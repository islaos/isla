// The Desk's status line: the item count or the selection's size on the left, key hints on the right.
import QtQuick
import qs.apps.files
import qs.apps.files.widgets
import qs.services.state
import "status/view-hints.js" as ViewHints

Item {
    id: status

    // The Desk (FilesView): its controllers and panels.
    required property var desk

    // In Drive the entry under the cursor is a file: Enter previews it.
    readonly property bool driveFile: {
        const e = desk.folder.isDrive ? desk.folder.entries[desk.selection.current] : null;
        return e !== null && e !== undefined && !e.dir;
    }

    // "5 items", or "2 selected, 4 kB" (folders add no size); in Drive
    // "15 folders in Pessoal", or why it is not listed.
    function summary() {
        const entries = desk.folder.entries;
        const selection = desk.selection;
        const n = entries.length;
        if (selection.count === 0)
            return desk.folder.loading && n === 0 ? "" : (desk.folder.isDrive ? driveSummary() : qsTrId("files.statusLine.nItemS", n));
        let bytes = 0;
        let dirs = 0;
        for (const e of entries)
            if (selection.paths[e.path]) {
                if (e.dir)
                    dirs++;
                else
                    bytes += e.size;
            }
        return qsTrId("files.statusLine.nSelected", selection.count) + (selection.count > dirs ? ", " + Files.formatSize(bytes) : "");
    }

    function driveSummary() {
        const folder = desk.folder;
        if (folder.driveError === "signedOut")
            return qsTrId("files.statusLine.signedOut");
        if (folder.driveError === "offline")
            return qsTrId("files.statusLine.offline");
        const n = folder.entries.length;
        const dirs = folder.entries.every(e => e.dir);
        return (dirs ? qsTrId("files.statusLine.nFolderSIn", n) : qsTrId("files.statusLine.nItemSIn", n)).arg(folder.driveLabel);
    }

    height: 30
    visible: !desk.searching

    Text {
        x: 12
        anchors.verticalCenter: parent.verticalCenter
        text: status.summary()
        font.family: Theme.font
        font.pixelSize: Theme.fs(12)
        color: Theme.inkDim
        renderType: Theme.textRendering
    }

    // The keys for what is in hand, as the mock sets them: what can act
    // now, never a key that would do nothing here. Space and Enter in
    // Drive keep their own wording (files preview, folders open).
    function hints() {
        const folder = desk.folder;
        const n = desk.selection.count;
        const view = ViewHints.viewHints(IslaState.filesView === "grid", desk.zoom.available);
        const search = {
            // i18n: not text
            "keys": ["Ctrl", "F"],
            "text": qsTrId("files.statusLine.search")
        };
        if (desk.rename.path !== "")
            return [
                {
                    // i18n: not text
                    "keys": ["Enter"],
                    "text": qsTrId("files.statusLine.keep")
                },
                {
                    // i18n: not text
                    "keys": ["Esc"],
                    "text": qsTrId("files.statusLine.cancel")
                }
            ];
        if (folder.isDrive)
            return [
                {
                    // i18n: not text
                    "keys": ["Space"],
                    "text": qsTrId("files.statusLine.quickLook"),
                    "hidden": !driveFile
                },
                {
                    // i18n: not text
                    "keys": ["Enter"],
                    "text": driveFile ? qsTrId("files.statusLine.preview") : qsTrId("files.statusLine.open")
                }
            ].filter(h => !h.hidden);
        if (folder.isTrash && n > 0)
            return [
                {
                    // i18n: not text
                    "keys": ["Enter"],
                    "text": qsTrId("files.statusLine.restore")
                },
                {
                    // i18n: not text
                    "keys": ["Shift", "Del"],
                    "text": qsTrId("files.statusLine.deleteForever")
                }
            ];
        if (n > 1)
            return [
                {
                    // i18n: not text
                    "keys": ["Enter"],
                    "text": qsTrId("files.statusLine.open")
                },
                {
                    // i18n: not text
                    "keys": ["Ctrl", "C"],
                    "text": qsTrId("files.statusLine.copy")
                },
                {
                    // i18n: not text
                    "keys": ["Del"],
                    "text": qsTrId("files.statusLine.trash")
                },
                {
                    // i18n: not text
                    "keys": ["Esc"],
                    "text": qsTrId("files.statusLine.clear")
                }
            ];
        if (n === 1)
            return [
                {
                    // i18n: not text
                    "keys": ["Space"],
                    "text": qsTrId("files.statusLine.look")
                },
                {
                    // i18n: not text
                    "keys": ["Enter"],
                    "text": qsTrId("files.statusLine.open")
                }
            ].concat(folder.isPacked || folder.isRecent ? [] : [
                {
                    // i18n: not text
                    "keys": ["F2"],
                    "text": qsTrId("files.statusLine.rename")
                },
                {
                    // i18n: not text
                    "keys": ["Del"],
                    "text": qsTrId("files.statusLine.trash")
                }
            ]);
        return desk.ops.canMakeFolder() ? [search,
            {
                // i18n: not text
                "keys": ["Ctrl", "Shift", "N"],
                "text": qsTrId("files.statusLine.newFolder")
            },
            ...view] : [search, ...view];
    }

    Row {
        anchors.right: parent.right
        anchors.rightMargin: 6
        anchors.verticalCenter: parent.verticalCenter
        spacing: 14
        visible: status.width > 560 && !status.desk.pick.picking

        Repeater {
            model: status.hints()

            KeyHint {
                required property var modelData

                keys: modelData.keys
                text: modelData.text
            }
        }
    }
}
