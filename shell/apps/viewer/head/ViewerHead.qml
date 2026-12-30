// Isla Viewer's head, 40 tall and always there: the file's icon, name and "{n} of {total} in {folder}", the zoom in the centre, the actions and Close on the right.
import QtQuick
import qs.apps.files
import qs.apps.viewer
import qs.apps.viewer.parts
import qs.services.state

// The mock's `.vhead`: the icon 40 round on `accentTint` with the kind's
// glyph 20 in the accent, 12 gap, the name 15 bold (elided in the
// middle) over the position 12 dim, 4 apart; the zoom centred on the
// head (pictures only: a video has none); the actions 36 round, 4
// apart, then a 1 x 24 separator and Close, quiet. Edit is gone for a
// video. Each button names its key in the tooltip.
Item {
    id: head

    required property var frame

    implicitHeight: 40

    HeadWho {
        limit: (zoom.visible ? zoom.x : acts.x) - 12 - 4 - 52
    }

    ZoomControls {
        id: zoom

        anchors.centerIn: parent
        visible: !Viewer.video && head.frame.port !== null
        port: head.frame.port
        tips: head.frame.tips
    }

    Row {
        id: acts

        anchors.right: parent.right
        anchors.verticalCenter: parent.verticalCenter
        spacing: 4

        ViewerButton {
            glyph: Theme.glyph.copy
            tipTitle: qsTr("Copy")
            tipKey: "Ctrl+C" // i18n: not text
            tips: head.frame.tips
            onClicked: Viewer.copy()
        }
        ViewerButton {
            visible: !Viewer.video
            glyph: Theme.glyph.pen
            tipTitle: qsTr("Edit in Annotate")
            tipKey: "E"
            tips: head.frame.tips
            available: head.frame.canEdit
            onClicked: Viewer.edit()
        }
        ViewerButton {
            glyph: Theme.glyph.folder
            tipTitle: Files.appOff ? qsTr("Show in folder") : qsTr("Show in Isla Files")
            tipKey: "F"
            tips: head.frame.tips
            onClicked: Viewer.showInFiles()
        }
        ViewerButton {
            glyph: Theme.glyph.trashCanOutline
            tipTitle: qsTr("Move to Trash")
            tipKey: "Delete" // i18n: not text
            tips: head.frame.tips
            onClicked: Viewer.moveToTrash()
        }
        ViewerButton {
            glyph: Theme.glyph.information
            on: head.frame.infoOpen
            tipTitle: qsTr("Info")
            tipKey: "I"
            tips: head.frame.tips
            onClicked: head.frame.infoOpen = !head.frame.infoOpen
        }
        Item {
            anchors.verticalCenter: parent.verticalCenter
            width: 9
            height: 24

            Rectangle {
                anchors.centerIn: parent
                width: 1
                height: 24
                color: Theme.fillHover
            }
        }
        ViewerButton {
            glyph: Theme.glyph.close
            quiet: true
            tipTitle: qsTr("Close")
            tipKey: "Esc" // i18n: not text
            tips: head.frame.tips
            onClicked: Viewer.back()
        }
    }
}
