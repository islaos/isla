// The Desk's toolbar: back and forward, the path bar, search, list or grid, view options, new folder or Empty Trash, shelf; it shows only what can act.
import QtQuick
import qs.apps.files
import qs.apps.files.browser
import qs.apps.files.desk.toolbar
import qs.apps.files.widgets
import qs.services.state
import qs.ui

Item {
    id: toolbar

    // The Desk (FilesView): its controllers and panels.
    required property var desk
    readonly property alias pathBar: pathBar

    height: 40

    // Drive could not be listed (signed out or offline): nothing to arrange or make.
    readonly property bool driveDown: desk.folder.driveError !== ""
    // Nothing to arrange: an empty folder or a read error (not while the folder is being read or a search is up).
    readonly property bool nothingToShow: desk.folder.entries.length === 0 && !desk.folder.loading && !desk.searching
    readonly property bool hideView: driveDown || nothingToShow

    Row {
        id: history

        anchors.verticalCenter: parent.verticalCenter
        spacing: 4

        IconButton {
            diameter: 36
            glyph: FileIcons.back
            label: qsTrId("files.deskToolbar.back")
            available: toolbar.desk.history.back.length > 0
            onClicked: toolbar.desk.history.goBack()
        }
        IconButton {
            diameter: 36
            glyph: FileIcons.forward
            label: qsTrId("files.deskToolbar.forward")
            available: toolbar.desk.history.forward.length > 0
            onClicked: toolbar.desk.history.goForward()
        }
    }

    PathBar {
        id: pathBar

        anchors.left: history.right
        anchors.leftMargin: 8
        anchors.right: tools.left
        anchors.rightMargin: 8
        anchors.verticalCenter: parent.verticalCenter
        desk: toolbar.desk
    }

    Row {
        id: tools

        anchors.right: parent.right
        // The mock's toolbar ends 7 px short of the column (its path bar is sized for a wider segmented control).
        anchors.rightMargin: 7
        anchors.verticalCenter: parent.verticalCenter
        spacing: 8

        SearchPill {
            anchors.verticalCenter: parent.verticalCenter
            desk: toolbar.desk
            wide: toolbar.width > 640
            onActivated: toolbar.toggleSearch()
        }
        ViewControls {
            anchors.verticalCenter: parent.verticalCenter
            visible: !toolbar.hideView
            desk: toolbar.desk
        }
        IconButton {
            visible: !toolbar.desk.folder.isTrash && !toolbar.driveDown && !toolbar.desk.pick.picking
            available: toolbar.desk.ops.canMakeFolder()
            diameter: 36
            glyph: FileIcons.newFolder
            label: qsTrId("files.deskToolbar.newFolder")
            onClicked: toolbar.desk.ops.newFolder()
        }
        DeskButton {
            anchors.verticalCenter: parent.verticalCenter
            visible: toolbar.desk.folder.isTrash && toolbar.desk.folder.entries.length > 0 && !toolbar.desk.pick.picking
            text: qsTrId("files.deskToolbar.emptyTrash")
            danger: true
            fontSize: 12
            onClicked: toolbar.desk.ops.emptyTrash()
        }
        // The shelf shows while it holds something or is open (the item menu adds to it).
        IconButton {
            visible: !toolbar.desk.pick.picking && (Files.shelf.length > 0 || toolbar.desk.shelfOpen)
            diameter: 36
            glyph: FileIcons.shelf
            label: qsTrId("files.deskToolbar.shelf")
            on: toolbar.desk.shelfOpen
            badge: Files.shelf.length
            dropHot: shelfDrop.containsDrag
            onClicked: toolbar.desk.shelfOpen = !toolbar.desk.shelfOpen

            DropArea {
                id: shelfDrop

                anchors.fill: parent
                keys: ["isla-files"]
                enabled: !toolbar.desk.dnd.fromShelf
                onDropped: drag => {
                    toolbar.desk.ops.addToShelf(toolbar.desk.dnd.paths);
                    drag.accept();
                }
            }
        }
    }

    function toggleSearch() {
        if (desk.searching)
            desk.closeSearch();
        else
            desk.openSearch("");
    }
}
