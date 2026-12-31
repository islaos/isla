pragma ComponentBehavior: Bound

// The shelf panel: files collected from anywhere, to move, copy, send or print together.
import QtQuick
import qs.apps.files
import qs.apps.files.widgets
import qs.services.demo
import qs.services.state
import qs.ui
import qs.ui.scroll

// The shelf (concept 6) as the Desk's right panel: files collected from
// anywhere, kept by the core until cleared. Move or copy them all into the
// folder on screen, put them on the clipboard for another app (Send),
// print them. Files dropped on the panel join it; a row dragged onto a
// folder moves that one file there. In demo mode the names and places of
// items outside ~/Demo blur, and Move leaves out the folder's name.
Rectangle {
    id: panel

    required property var desk

    readonly property int count: Files.shelf.length
    readonly property int sources: {
        const seen = {};
        for (const item of Files.shelf)
            seen[item.from] = true;
        return Object.keys(seen).length;
    }
    readonly property bool canDrop: !desk.folder.isVirtual && desk.folder.path !== "" && desk.folder.writable
    readonly property string folderName: desk.folder.path === Files.home ? qsTrId("files.shelfPanel.home") : Files.baseName(desk.folder.path)
    readonly property bool folderVeiled: desk.folder.path !== Files.home && !Demo.reveals(desk.folder.path)

    function paths() {
        return Files.shelf.map(item => item.path);
    }

    color: drop.containsDrag ? Qt.tint(Theme.raised, Theme.accentTint) : Theme.raised
    radius: 20
    border.width: 1
    border.color: drop.containsDrag ? Theme.accent : Theme.line

    DropArea {
        id: drop

        anchors.fill: parent
        keys: ["isla-files"]
        enabled: !panel.desk.dnd.fromShelf
        onDropped: drag => {
            Files.shelfAdd(panel.desk.dnd.paths);
            drag.accept();
        }
    }

    Column {
        id: head

        x: 16
        y: 16
        width: parent.width - 32
        spacing: 4

        Row {
            spacing: 8

            Glyph {
                anchors.verticalCenter: parent.verticalCenter
                text: FileIcons.shelf
                size: 17
            }
            Text {
                anchors.verticalCenter: parent.verticalCenter
                text: qsTrId("files.shelfPanel.shelf")
                font.family: Theme.font
                font.pixelSize: Theme.fs(16)
                font.weight: Font.Bold
                color: Theme.ink
                renderType: Theme.textRendering
            }
        }
        Text {
            width: parent.width
            text: panel.count === 0 ? qsTrId("files.shelfPanel.dropFilesHereOrPress") : qsTrId("files.shelfPanel.fromKeptUntilYouClear").arg(qsTrId("files.shelfPanel.nItemS", panel.count)).arg(qsTrId("files.shelfPanel.nPlaceS", panel.sources))
            wrapMode: Text.Wrap
            font.family: Theme.font
            font.pixelSize: Theme.fs(12)
            color: Theme.inkFaint
            renderType: Theme.textRendering
        }
    }

    ListView {
        id: list

        anchors.top: head.bottom
        anchors.topMargin: 12
        anchors.bottom: actions.top
        anchors.bottomMargin: 10
        x: 8
        width: parent.width - 16
        clip: true
        spacing: 2
        model: Files.shelf
        boundsBehavior: Flickable.StopAtBounds

        delegate: ShelfRow {
            required property var modelData

            width: list.width
            item: modelData
            desk: panel.desk
        }

        EdgeScroll {}
    }

    ShelfActions {
        id: actions

        anchors.bottom: parent.bottom
        anchors.bottomMargin: 12
        x: 12
        width: parent.width - 24
        desk: panel.desk
        count: panel.count
        canDrop: panel.canDrop
        folderName: panel.folderName
        folderVeiled: panel.folderVeiled
    }
}
