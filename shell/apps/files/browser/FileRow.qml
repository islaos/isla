pragma ComponentBehavior: Bound

// One row of the Desk's list: glyph, name, backup badge, a dim note, size and date, a drop target for folders.
import QtQuick
import qs.apps.files
import qs.apps.files.cloud
import qs.apps.files.widgets
import qs.services.demo
import qs.services.state

// An entry of the Desk's list. A backed up folder wears its backup badge
// after the name. The dim note after it says where a recent file lives or
// where a trashed one came from; in Drive, which folder of this computer a
// backup folder is fed by, or what Older versions holds. Folder rows take
// drops (into Drive they copy).
Item {
    id: row

    required property int index
    // The FileList (column widths, whether it is on screen) and its band.
    required property var view
    required property Item band
    readonly property var desk: view.desk
    readonly property var folder: desk.folder
    readonly property var entry: folder.at(index)
    readonly property bool selected: desk.selection.paths[entry.path] === true
    readonly property bool current: desk.selection.current === index
    readonly property bool renaming: desk.rename.path === entry.path
    readonly property var badge: folder.backupBadge(entry)
    readonly property string note: folder.isDrive ? driveNote() : (folder.isPacked ? Files.tilde(Files.drive.packed.sourceNote(folder.path, entry.name)) : (folder.isVirtual ? Files.tilde(folder.isTrash ? Files.parentOf(entry.origin || "") : entry.parent) : ""))

    function driveNote() {
        if (entry.olderVersions)
            return "Removed and replaced files, by date";
        if (entry.packed)
            return Files.drive.backups.filter(b => b.mode === "packed" && b.remote === folder.driveRemote).map(b => Files.baseName(b.source)).join(", ");
        const backup = entry.backup;
        if (!backup)
            return "";
        const kept = Files.drive.backups.find(b => b.id === backup.id);
        return "Backup of " + Files.tilde(backup.source) + ", " + backup.mode + (!kept || kept.daily !== "" ? " every night" : " when asked");
    }

    width: ListView.view ? ListView.view.width : 0
    height: 40

    Rectangle {
        anchors.fill: parent
        anchors.topMargin: 1
        anchors.bottomMargin: 1
        radius: 10
        color: folderDrop.containsDrag ? Theme.accent : (row.selected ? Theme.selected : (mouse.containsMouse ? Theme.hover : "transparent"))
        border.width: row.current && row.desk.contentFocused ? 1 : 0
        border.color: Qt.alpha(Theme.accent, 0.7)
        opacity: row.desk.ops.isCut(row.entry.path) ? 0.5 : 1

        FileThumb {
            id: icon

            x: 12
            anchors.verticalCenter: parent.verticalCenter
            width: 20
            height: 20
            entry: row.entry
            glyphOnly: true
            tile: false
        }

        Text {
            id: name

            anchors.left: icon.right
            anchors.leftMargin: 12
            anchors.verticalCenter: parent.verticalCenter
            width: Math.min(implicitWidth, parent.width - icon.width - 36 - row.view.sizeWidth - row.view.dateWidth - (where.visible ? 60 : 0) - (mark.visible ? mark.width + 8 : 0))
            visible: !row.renaming
            text: row.folder.displayName(row.entry)
            elide: Text.ElideMiddle
            font.family: Theme.font
            font.pixelSize: Theme.fs(14)
            color: folderDrop.containsDrag ? Theme.inkOnAccent : (row.entry.hidden && !row.selected ? Theme.inkDim : Theme.ink)
            renderType: Theme.textRendering
            // Demo mode: a trashed item counts where it came from.
            layer.enabled: !Demo.reveals(row.entry.origin || row.entry.path)
            layer.effect: DemoBlur {}
        }

        BackupMark {
            id: mark

            anchors.left: name.right
            anchors.leftMargin: 8
            anchors.verticalCenter: parent.verticalCenter
            visible: !row.renaming && row.badge !== null
            desk: row.desk
            badge: row.badge
        }

        // The glyph and the name: a left press beside them goes to the
        // rubber band.
        Item {
            id: nameArea

            x: 6
            width: name.x + name.width + 8 - x
            height: parent.height
        }

        Text {
            id: where

            anchors.left: mark.visible ? mark.right : name.right
            anchors.leftMargin: mark.visible ? 8 : 10
            anchors.right: size.left
            anchors.rightMargin: 12
            anchors.verticalCenter: parent.verticalCenter
            visible: !row.renaming && row.note !== ""
            text: row.note
            elide: row.folder.isDrive ? Text.ElideRight : Text.ElideLeft
            font.family: Theme.font
            font.pixelSize: Theme.fs(12)
            color: row.selected ? Theme.inkDim : Theme.inkFaint
            renderType: Theme.textRendering
            layer.enabled: !Demo.reveals(row.entry.origin || row.entry.path)
            layer.effect: DemoBlur {}
        }

        Loader {
            active: row.renaming && row.view.visible
            anchors.left: icon.right
            anchors.leftMargin: 8
            anchors.verticalCenter: parent.verticalCenter
            width: parent.width - icon.width - 40 - row.view.sizeWidth - row.view.dateWidth
            height: 28

            sourceComponent: RenameField {
                name: row.entry.name
                onCommit: text => row.desk.rename.commit(row.entry.path, text)
                onCancel: row.desk.rename.cancel()
            }
        }

        Text {
            id: size

            anchors.right: parent.right
            anchors.rightMargin: row.view.dateWidth + 12
            anchors.verticalCenter: parent.verticalCenter
            width: row.view.sizeWidth
            horizontalAlignment: Text.AlignRight
            text: row.entry.dir ? (row.entry.items >= 0 ? row.entry.items + (row.entry.items === 1 ? " item" : " items") : "") : Files.formatSize(row.entry.size)
            font.family: Theme.font
            font.pixelSize: Theme.fs(12)
            color: folderDrop.containsDrag ? Theme.inkOnAccent : (row.selected ? Theme.ink : Theme.inkDim)
            renderType: Theme.textRendering
        }

        Text {
            anchors.right: parent.right
            anchors.rightMargin: 12
            anchors.verticalCenter: parent.verticalCenter
            width: row.view.dateWidth
            horizontalAlignment: Text.AlignRight
            text: Files.formatDate(row.folder.timeOf(row.entry))
            font.family: Theme.font
            font.pixelSize: Theme.fs(12)
            color: folderDrop.containsDrag ? Theme.inkOnAccent : (row.selected ? Theme.ink : Theme.inkDim)
            renderType: Theme.textRendering
        }
    }

    ItemMouse {
        id: mouse

        anchors.fill: parent
        enabled: !row.renaming
        desk: row.desk
        index: row.index
        band: row.band
        body: nameArea
    }

    DropArea {
        id: folderDrop

        anchors.fill: parent
        keys: ["isla-files"]
        enabled: row.entry.dir && !row.entry.packed && !row.folder.isTrash && !row.folder.isPacked && row.desk.dnd.paths.indexOf(row.entry.path) < 0
        onDropped: drag => {
            row.desk.dnd.dropOn(row.entry.path);
            drag.accept();
        }
    }
}
