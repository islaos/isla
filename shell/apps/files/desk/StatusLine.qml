// The Desk's status line: the item count or the selection's size on the left, key hints on the right.
import QtQuick
import qs.apps.files
import qs.apps.files.widgets
import qs.services.state

Item {
    id: status

    // The Desk (FilesView): its controllers and panels.
    required property var desk

    // "5 items", or "2 selected, 4 kB" (folders add no size).
    function summary() {
        const entries = desk.folder.entries;
        const selection = desk.selection;
        const n = entries.length;
        if (selection.count === 0)
            return desk.folder.loading && n === 0 ? "" : n + (n === 1 ? " item" : " items");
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
            keys: ["Space"]
            text: "Quick Look"
        }
        KeyHint {
            keys: status.desk.shelfOpen ? ["Ctrl", "Shift", "V"] : ["Ctrl", "A"]
            text: status.desk.shelfOpen ? "Drop the shelf here" : "Select all"
        }
        KeyHint {
            keys: status.desk.shelfOpen ? ["Ctrl", "D"] : ["Ctrl", "L"]
            text: status.desk.shelfOpen ? "Add to shelf" : "Type a path"
        }
    }
}
