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

    Row {
        anchors.right: parent.right
        anchors.rightMargin: 6
        anchors.verticalCenter: parent.verticalCenter
        spacing: 14
        visible: status.width > 560 && !status.desk.pick.picking

        KeyHint {
            visible: !status.desk.folder.isDrive || status.driveFile
            keys: ["Space"]
            text: "Quick Look"
        }
        // In Drive folders open and files preview (no app opens them).
        KeyHint {
            visible: status.desk.folder.isDrive
            keys: ["Enter"]
            text: status.driveFile ? "Preview" : "Open"
        }
        // A packed backup is read only: copying out is how it is restored.
        KeyHint {
            visible: !status.desk.folder.isDrive
            keys: status.desk.folder.isPacked ? ["Ctrl", "C"] : (status.desk.shelfOpen ? ["Ctrl", "Shift", "V"] : ["Ctrl", "A"])
            text: status.desk.folder.isPacked ? "Copy" : (status.desk.shelfOpen ? "Drop the shelf here" : "Select all")
        }
        KeyHint {
            visible: !status.desk.folder.isDrive
            keys: status.desk.shelfOpen ? ["Ctrl", "D"] : ["Ctrl", "L"]
            text: status.desk.shelfOpen ? "Add to shelf" : "Type a path"
        }
    }
}
