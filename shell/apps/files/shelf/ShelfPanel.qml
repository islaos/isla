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
    readonly property string folderName: desk.folder.path === Files.home ? "Home" : Files.baseName(desk.folder.path)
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
                text: "Shelf"
                font.family: Theme.font
                font.pixelSize: Theme.fs(16)
                font.weight: Font.Bold
                color: Theme.ink
                renderType: Theme.textRendering
            }
        }
        Text {
            width: parent.width
            text: panel.count === 0 ? "Drop files here or press Ctrl+D to collect them from any folder." : panel.count + (panel.count === 1 ? " item" : " items") + " from " + panel.sources + (panel.sources === 1 ? " place" : " places") + ", kept until you clear them"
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

        delegate: Item {
            id: row

            required property var modelData
            readonly property var item: modelData

            width: list.width
            height: 54

            Rectangle {
                anchors.fill: parent
                radius: 12
                color: rowMouse.containsMouse ? Theme.fill : "transparent"
            }

            FileThumb {
                id: thumb

                x: 8
                anchors.verticalCenter: parent.verticalCenter
                width: 42
                height: 42
                entry: row.item
            }
            Column {
                anchors.left: thumb.right
                anchors.leftMargin: 10
                anchors.right: remove.left
                anchors.rightMargin: 4
                anchors.verticalCenter: parent.verticalCenter
                spacing: 2
                layer.enabled: !Demo.reveals(row.item.path)
                layer.effect: DemoBlur {}

                Text {
                    width: parent.width
                    text: row.item.name
                    elide: Text.ElideMiddle
                    font.family: Theme.font
                    font.pixelSize: Theme.fs(13)
                    color: Theme.ink
                    renderType: Theme.textRendering
                }
                Text {
                    width: parent.width
                    text: "from " + row.item.from
                    elide: Text.ElideLeft
                    font.family: Theme.font
                    font.pixelSize: Theme.fs(11)
                    color: Theme.inkFaint
                    renderType: Theme.textRendering
                }
            }

            MouseArea {
                id: rowMouse

                property bool dragged: false

                anchors.fill: parent
                hoverEnabled: true
                preventStealing: true
                drag.target: panel.desk.dragProxy
                drag.threshold: 8
                onPressed: mouse => {
                    dragged = false;
                    const pos = mapToItem(panel.desk, mouse.x, mouse.y);
                    panel.desk.dragProxy.x = pos.x - 14;
                    panel.desk.dragProxy.y = pos.y - 14;
                }
                drag.onActiveChanged: {
                    if (drag.active) {
                        dragged = true;
                        panel.desk.dnd.start([row.item.path], true);
                    }
                }
                onReleased: mouse => {
                    if (panel.desk.dnd.active)
                        panel.desk.dnd.finish(mouse.modifiers & Qt.ShiftModifier);
                }
                onDoubleClicked: panel.desk.quickLookEntries([row.item], 0)
            }

            IconButton {
                id: remove

                anchors.right: parent.right
                anchors.rightMargin: 4
                anchors.verticalCenter: parent.verticalCenter
                diameter: 26
                glyph: FileIcons.close
                label: "Remove from shelf"
                opacity: rowMouse.containsMouse || hovered ? 1 : 0.5
                onClicked: Files.shelfRemove([row.item.path])
            }
        }

        EdgeScroll {}
    }

    Column {
        id: actions

        anchors.bottom: parent.bottom
        anchors.bottomMargin: 12
        x: 12
        width: parent.width - 24
        spacing: 8
        visible: panel.count > 0

        DeskButton {
            width: parent.width
            height: 40
            primary: true
            glyph: FileIcons.move
            text: "Move " + panel.count + (panel.folderVeiled ? " here" : " to " + panel.folderName)
            available: panel.canDrop
            onClicked: panel.desk.ops.dropShelf(false)
        }
        Row {
            width: parent.width
            spacing: 8

            DeskButton {
                width: (parent.width - 8) / 2
                glyph: FileIcons.copy
                text: "Copy here"
                available: panel.canDrop
                onClicked: panel.desk.ops.dropShelf(true)
            }
            DeskButton {
                width: (parent.width - 8) / 2
                glyph: FileIcons.share
                text: "Send"
                onClicked: {
                    Files.setClip(panel.paths(), false);
                    panel.desk.toast("Copied " + panel.count + (panel.count === 1 ? " file" : " files") + ", paste in any app");
                }
            }
        }
        Row {
            width: parent.width
            spacing: 8

            DeskButton {
                width: (parent.width - 8) / 2
                quiet: true
                glyph: FileIcons.printer
                text: "Print"
                fontSize: 12
                available: Files.shelf.some(item => !item.dir)
                onClicked: panel.desk.printPaths(Files.shelf.filter(item => !item.dir).map(item => item.path))
            }
            DeskButton {
                width: (parent.width - 8) / 2
                quiet: true
                text: "Clear shelf"
                fontSize: 12
                onClicked: Files.shelfClear()
            }
        }
    }
}
