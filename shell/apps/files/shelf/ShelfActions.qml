// The shelf's action buttons: Move, Copy here, Send, Print and Clear shelf.
import QtQuick
import qs.apps.files
import qs.apps.files.widgets
import qs.services.state

// Acts on everything on the shelf through `desk` (ops, toast, printPaths).
// `canDrop` says whether the folder on screen takes files; `folderVeiled`
// leaves the folder's name out of Move in demo mode.
Column {
    id: actions

    required property var desk
    property int count: 0
    property bool canDrop: false
    property string folderName: ""
    property bool folderVeiled: false

    spacing: 8
    visible: count > 0

    DeskButton {
        width: parent.width
        height: 40
        primary: true
        glyph: FileIcons.move
        text: "Move " + actions.count + (actions.folderVeiled ? " here" : " to " + actions.folderName)
        available: actions.canDrop
        onClicked: actions.desk.ops.dropShelf(false)
    }
    Row {
        width: parent.width
        spacing: 8

        DeskButton {
            width: (parent.width - 8) / 2
            glyph: FileIcons.copy
            text: "Copy here"
            available: actions.canDrop
            onClicked: actions.desk.ops.dropShelf(true)
        }
        DeskButton {
            width: (parent.width - 8) / 2
            glyph: FileIcons.share
            text: "Send"
            onClicked: {
                Files.setClip(Files.shelf.map(item => item.path), false);
                actions.desk.toast("Copied " + actions.count + (actions.count === 1 ? " file" : " files") + ", paste in any app");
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
            onClicked: actions.desk.printPaths(Files.shelf.filter(item => !item.dir).map(item => item.path))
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
