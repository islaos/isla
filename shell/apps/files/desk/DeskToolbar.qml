// The Desk's toolbar: back and forward, the path bar, search, list or grid, sort, hidden files, new folder, shelf.
import QtQuick
import qs.apps.files
import qs.apps.files.browser
import qs.apps.files.widgets
import qs.services.demo
import qs.services.state
import qs.ui

Item {
    id: toolbar

    // The Desk (FilesView): its controllers and panels.
    required property var desk
    readonly property alias pathBar: pathBar

    height: 40

    Row {
        id: history

        anchors.verticalCenter: parent.verticalCenter
        spacing: 2

        IconButton {
            glyph: FileIcons.back
            label: "Back"
            available: toolbar.desk.history.back.length > 0
            onClicked: toolbar.desk.history.goBack()
        }
        IconButton {
            glyph: FileIcons.forward
            label: "Forward"
            available: toolbar.desk.history.forward.length > 0
            onClicked: toolbar.desk.history.goForward()
        }
    }

    PathBar {
        id: pathBar

        anchors.left: history.right
        anchors.leftMargin: 10
        anchors.right: tools.left
        anchors.rightMargin: 10
        anchors.verticalCenter: parent.verticalCenter
        desk: toolbar.desk
    }

    Row {
        id: tools

        anchors.right: parent.right
        anchors.verticalCenter: parent.verticalCenter
        spacing: 4

        // A search field look-alike when there is room, else a button;
        // both open the search panel.
        Rectangle {
            anchors.verticalCenter: parent.verticalCenter
            visible: toolbar.width > 640
            width: 180
            height: 34
            radius: 17
            color: searchMouse.containsMouse ? Theme.fillHover : Theme.fill

            Glyph {
                id: searchGlyph

                x: 12
                anchors.verticalCenter: parent.verticalCenter
                text: FileIcons.search
                size: 16
                color: Theme.inkDim
            }
            Text {
                anchors.left: searchGlyph.right
                anchors.leftMargin: 8
                anchors.right: parent.right
                anchors.rightMargin: 12
                anchors.verticalCenter: parent.verticalCenter
                text: "Search in " + (toolbar.desk.folder.path === Files.home || toolbar.desk.folder.isVirtual ? "Home" : Files.baseName(toolbar.desk.folder.path))
                elide: Text.ElideRight
                font.family: Theme.font
                font.pixelSize: Theme.fs(13)
                color: Theme.inkFaint
                renderType: Theme.textRendering
                // Demo mode: the folder's name.
                layer.enabled: toolbar.desk.folder.path !== Files.home && !toolbar.desk.folder.isVirtual && !Demo.reveals(toolbar.desk.folder.path)
                layer.effect: DemoBlur {}
            }
            MouseArea {
                id: searchMouse

                anchors.fill: parent
                hoverEnabled: true
                cursorShape: Qt.PointingHandCursor
                onClicked: toolbar.toggleSearch()
            }
        }
        IconButton {
            visible: toolbar.width <= 640
            glyph: FileIcons.search
            label: "Search"
            on: toolbar.desk.searching
            onClicked: toolbar.toggleSearch()
        }

        // List or grid, as one segmented control.
        Rectangle {
            anchors.verticalCenter: parent.verticalCenter
            width: 74
            height: 36
            radius: 18
            color: Theme.fill

            Row {
                anchors.centerIn: parent
                spacing: 2

                IconButton {
                    diameter: 32
                    glyph: FileIcons.list
                    label: "List"
                    on: IslaState.filesView === "list"
                    onClicked: IslaState.setFilesPref("filesView", "list")
                }
                IconButton {
                    diameter: 32
                    glyph: FileIcons.grid
                    label: "Grid"
                    on: IslaState.filesView === "grid"
                    onClicked: IslaState.setFilesPref("filesView", "grid")
                }
            }
        }
        IconButton {
            glyph: IslaState.filesSortDesc ? FileIcons.sortDown : FileIcons.sortUp
            label: "Sort"
            onClicked: {
                const pos = mapToItem(toolbar.desk, 0, height + 4);
                toolbar.desk.menus.openSortMenu(pos.x - 160, pos.y);
            }
        }
        IconButton {
            glyph: IslaState.filesHidden ? FileIcons.eye : FileIcons.eyeOff
            label: "Hidden files"
            on: IslaState.filesHidden
            onClicked: IslaState.setFilesPref("filesHidden", !IslaState.filesHidden)
        }
        IconButton {
            visible: !toolbar.desk.folder.isTrash && !toolbar.desk.pick.picking
            available: toolbar.desk.ops.canMakeFolder()
            glyph: FileIcons.newFolder
            label: "New folder"
            onClicked: toolbar.desk.ops.newFolder()
        }
        DeskButton {
            anchors.verticalCenter: parent.verticalCenter
            visible: toolbar.desk.folder.isTrash && !toolbar.desk.pick.picking
            available: toolbar.desk.folder.entries.length > 0
            text: "Empty Trash"
            danger: true
            fontSize: 12
            onClicked: toolbar.desk.ops.emptyTrash()
        }
        IconButton {
            visible: !toolbar.desk.pick.picking
            glyph: FileIcons.shelf
            label: "Shelf"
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
