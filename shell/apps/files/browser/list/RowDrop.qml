// The drop target of a list row: a folder takes the dragged files (into Drive they copy).
import QtQuick

DropArea {
    required property var desk
    required property var folder
    required property var entry

    anchors.fill: parent
    keys: ["isla-files"]
    enabled: entry.dir && !entry.packed && !folder.isTrash && !folder.isPacked && desk.dnd.paths.indexOf(entry.path) < 0
    onDropped: drag => {
        desk.dnd.dropOn(entry.path);
        drag.accept();
    }
}
