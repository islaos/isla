// The shelf's action buttons: Move, Copy here, Send, Print and Clear shelf.
import QtQuick
import qs.apps.files
import qs.apps.files.widgets
import qs.services.state
import "../../../services/i18n/fill.js" as Fill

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
        text: actions.folderVeiled ? qsTr("Move %1 here").arg(actions.count) : Fill.fill(qsTr("Move %1 to %2"), [actions.count, actions.folderName])
        available: actions.canDrop
        onClicked: actions.desk.ops.dropShelf(false)
    }
    Row {
        width: parent.width
        spacing: 8

        DeskButton {
            width: (parent.width - 8) / 2
            glyph: FileIcons.copy
            text: qsTr("Copy here")
            available: actions.canDrop
            onClicked: actions.desk.ops.dropShelf(true)
        }
        DeskButton {
            width: (parent.width - 8) / 2
            glyph: FileIcons.share
            text: qsTr("Send")
            onClicked: {
                Files.setClip(Files.shelf.map(item => item.path), false);
                actions.desk.toast(qsTr("Copied %n file(s), paste in any app", "", actions.count));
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
            text: qsTr("Print")
            fontSize: 12
            available: Files.shelf.some(item => !item.dir)
            onClicked: actions.desk.printPaths(Files.shelf.filter(item => !item.dir).map(item => item.path))
        }
        DeskButton {
            width: (parent.width - 8) / 2
            quiet: true
            text: qsTr("Clear shelf")
            fontSize: 12
            onClicked: Files.shelfClear()
        }
    }
}
