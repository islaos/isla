// Isla Viewer's head, 40 tall and always there: the file's icon, name and "{n} of {total} in {folder}", the zoom in the centre, the actions and Close on the right.
import QtQuick
import qs.apps.viewer
import qs.apps.viewer.parts
import qs.services.state
import qs.ui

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

    Row {
        id: who

        x: 4
        height: parent.height
        spacing: 12

        Rectangle {
            anchors.verticalCenter: parent.verticalCenter
            width: 40
            height: 40
            radius: 20
            color: Theme.accentTint

            Glyph {
                anchors.centerIn: parent
                size: 20
                color: Theme.accent
                text: Viewer.video ? Theme.glyph.filmstrip : Theme.glyph.image
            }
        }
        Column {
            anchors.verticalCenter: parent.verticalCenter
            width: Math.max(0, (zoom.visible ? zoom.x : acts.x) - 12 - who.x - 52)
            spacing: 4

            Text {
                width: parent.width
                text: Viewer.entry?.name ?? ""
                textFormat: Text.PlainText
                elide: Text.ElideMiddle
                font.family: Theme.font
                font.pixelSize: Theme.fs(15)
                font.weight: Font.Bold
                color: Theme.ink
                renderType: Theme.textRendering
                Accessible.role: Accessible.Heading
                Accessible.name: text
            }
            Text {
                width: parent.width
                text: Viewer.position
                textFormat: Text.PlainText
                elide: Text.ElideRight
                font.family: Theme.font
                font.pixelSize: Theme.fs(12)
                font.features: {
                    "tnum": 1
                }
                color: Theme.inkDim
                renderType: Theme.textRendering
            }
        }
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
            tipTitle: "Copy"
            tipKey: "Ctrl+C"
            tips: head.frame.tips
            onClicked: Viewer.copy()
        }
        ViewerButton {
            visible: !Viewer.video
            glyph: Theme.glyph.pen
            tipTitle: "Edit in Annotate"
            tipKey: "E"
            tips: head.frame.tips
            available: head.frame.canEdit
            onClicked: Viewer.edit()
        }
        ViewerButton {
            glyph: Theme.glyph.folder
            tipTitle: "Show in Isla Files"
            tipKey: "F"
            tips: head.frame.tips
            onClicked: Viewer.showInFiles()
        }
        ViewerButton {
            glyph: Theme.glyph.trashCanOutline
            tipTitle: "Move to Trash"
            tipKey: "Delete"
            tips: head.frame.tips
            onClicked: Viewer.moveToTrash()
        }
        ViewerButton {
            glyph: Theme.glyph.information
            on: head.frame.infoOpen
            tipTitle: "Info"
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
            tipTitle: "Close"
            tipKey: "Esc"
            tips: head.frame.tips
            onClicked: Viewer.close()
        }
    }
}
