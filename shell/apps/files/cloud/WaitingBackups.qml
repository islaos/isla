pragma ComponentBehavior: Bound

// The backups that wait for a signed-out Drive account: each folder with its last backup.
import QtQuick
import qs.apps.files
import qs.services.state
import qs.ui

Rectangle {
    id: box

    property var backups: []

    height: waitList.implicitHeight + 12
    visible: backups.length > 0
    radius: 14
    color: Theme.raised

    Column {
        id: waitList

        x: 6
        y: 6
        width: parent.width - 12

        Repeater {
            model: box.backups

            Item {
                id: line

                required property var modelData
                readonly property real last: modelData.status ? modelData.status.lastSuccess || 0 : 0

                width: waitList.width
                height: 28

                Glyph {
                    id: glyph

                    x: 8
                    anchors.verticalCenter: parent.verticalCenter
                    text: FileIcons.kinds.folder
                    size: 16
                    color: FileIcons.tints.folder
                }
                Text {
                    anchors.left: glyph.right
                    anchors.leftMargin: 8
                    anchors.right: lastText.left
                    anchors.rightMargin: 8
                    anchors.verticalCenter: parent.verticalCenter
                    text: Files.tilde(line.modelData.source)
                    elide: Text.ElideMiddle
                    font.family: Theme.font
                    font.pixelSize: Theme.fs(12)
                    color: Theme.ink
                    renderType: Theme.textRendering
                }
                Text {
                    id: lastText

                    anchors.right: parent.right
                    anchors.rightMargin: 8
                    anchors.verticalCenter: parent.verticalCenter
                    text: line.last > 0 ? qsTrId("files.waitingBackups.lastBackup").arg(Files.formatDate(line.last)) : qsTrId("files.waitingBackups.notBackedUpYet")
                    font.family: Theme.font
                    font.pixelSize: Theme.fs(12)
                    color: Theme.inkFaint
                    renderType: Theme.textRendering
                }
            }
        }
    }
}
