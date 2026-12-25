// The Desk's status line: the item count or the selection's size on the left, key hints on the right.
import QtQuick
import qs.apps.files
import qs.apps.files.widgets
import qs.services.state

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
            return desk.folder.loading && n === 0 ? "" : (desk.folder.isDrive ? driveSummary() : n + (n === 1 ? " item" : " items"));
        let bytes = 0;
        let dirs = 0;
        for (const e of entries)
            if (selection.paths[e.path]) {
                if (e.dir)
                    dirs++;
                else
                    bytes += e.size;
            }
        return selection.count + " selected" + (selection.count > dirs ? ", " + Files.formatSize(bytes) : "");
    }

    function driveSummary() {
        const folder = desk.folder;
        if (folder.driveError === "signedOut")
            return "Signed out";
        if (folder.driveError === "offline")
            return "Offline";
        const n = folder.entries.length;
        const dirs = folder.entries.every(e => e.dir);
        return n + (dirs ? (n === 1 ? " folder" : " folders") : (n === 1 ? " item" : " items")) + " in " + folder.driveLabel;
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
        const grid = IslaState.filesView === "grid";
        const view = grid ? {
            "keys": ["Ctrl", "2"],
            "text": "List"
        } : {
            "keys": ["Ctrl", "1"],
            "text": "Grid"
        };
        const search = {
            "keys": ["Ctrl", "F"],
            "text": "Search"
        };
        if (desk.rename.path !== "")
            return [
                {
                    "keys": ["Enter"],
                    "text": "Keep"
                },
                {
                    "keys": ["Esc"],
                    "text": "Cancel"
                }
            ];
        if (folder.isDrive)
            return [
                {
                    "keys": ["Space"],
                    "text": "Quick Look",
                    "hidden": !driveFile
                },
                {
                    "keys": ["Enter"],
                    "text": driveFile ? "Preview" : "Open"
                }
            ].filter(h => !h.hidden);
        if (folder.isTrash && n > 0)
            return [
                {
                    "keys": ["Enter"],
                    "text": "Restore"
                },
                {
                    "keys": ["Shift", "Del"],
                    "text": "Delete forever"
                }
            ];
        if (n > 1)
            return [
                {
                    "keys": ["Enter"],
                    "text": "Open"
                },
                {
                    "keys": ["Ctrl", "C"],
                    "text": "Copy"
                },
                {
                    "keys": ["Del"],
                    "text": "Trash"
                },
                {
                    "keys": ["Esc"],
                    "text": "Clear"
                }
            ];
        if (n === 1)
            return [
                {
                    "keys": ["Space"],
                    "text": "Look"
                },
                {
                    "keys": ["Enter"],
                    "text": "Open"
                }
            ].concat(folder.isPacked || folder.isRecent ? [] : [
                {
                    "keys": ["F2"],
                    "text": "Rename"
                },
                {
                    "keys": ["Del"],
                    "text": "Trash"
                }
            ]);
        return desk.ops.canMakeFolder() ? [search,
            {
                "keys": ["Ctrl", "Shift", "N"],
                "text": "New folder"
            },
            view] : [search, view];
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
