pragma ComponentBehavior: Bound

// One row of the Desk's list: glyph, name, backup badge, a dim note, size and date, a drop target for folders.
import QtQuick
import qs.apps.files.cloud
import qs.apps.files.browser.list
import qs.apps.files.widgets
import qs.services.state
import qs.ui.press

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

    width: ListView.view ? ListView.view.width : 0
    height: 40

    Rectangle {
        anchors.fill: parent
        anchors.topMargin: 1
        anchors.bottomMargin: 1
        radius: 10
        color: folderDrop.containsDrag ? Theme.accent : (row.selected ? Theme.selected : (mouse.pressed ? Theme.fillPress : (mouse.containsMouse ? Theme.hover : "transparent")))
        scale: feedback.value
        opacity: row.desk.ops.isCut(row.entry.path) ? 0.5 : 1

        PressFeedback {
            id: feedback

            pressed: mouse.pressed
            ring: row.current && row.desk.contentFocused && row.desk.keyed
        }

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

        RowName {
            id: name

            anchors.left: icon.right
            anchors.leftMargin: 12
            width: Math.min(implicitWidth, parent.width - icon.width - 36 - row.view.sizeWidth - row.view.dateWidth - (where.visible ? 60 : 0) - (mark.visible ? mark.width + 8 : 0))
            folder: row.folder
            entry: row.entry
            selected: row.selected
            renaming: row.renaming
            dropHot: folderDrop.containsDrag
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

        RowNote {
            id: where

            anchors.left: mark.visible ? mark.right : name.right
            anchors.leftMargin: mark.visible ? 8 : 10
            anchors.right: cells.sizeCell.left
            anchors.rightMargin: 12
            folder: row.folder
            entry: row.entry
            selected: row.selected
            renaming: row.renaming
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

        RowCells {
            id: cells

            folder: row.folder
            entry: row.entry
            selected: row.selected
            dropHot: folderDrop.containsDrag
            sizeWidth: row.view.sizeWidth
            dateWidth: row.view.dateWidth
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

    RowDrop {
        id: folderDrop

        desk: row.desk
        folder: row.folder
        entry: row.entry
    }
}
