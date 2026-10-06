pragma ComponentBehavior: Bound
// The files the print sheet will print: a thumbnail, the name and the size of each.
import QtQuick
import qs.apps.files
import qs.apps.files.widgets
import qs.services.demo
import qs.services.state

Column {
    id: list

    // File entries as the core's stat returns them.
    required property var files

    spacing: 6

    Repeater {
        model: list.files

        Item {
            id: fileRow

            required property var modelData

            width: list.width
            height: 38

            FileThumb {
                id: fileThumb

                anchors.verticalCenter: parent.verticalCenter
                width: 34
                height: 34
                entry: fileRow.modelData
            }

            Text {
                anchors.left: fileThumb.right
                anchors.leftMargin: 12
                anchors.right: fileSize.left
                anchors.rightMargin: 12
                anchors.verticalCenter: parent.verticalCenter
                elide: Text.ElideMiddle
                text: fileRow.modelData.name
                font.family: Theme.font
                font.pixelSize: Theme.fs(14)
                color: Theme.ink
                renderType: Theme.textRendering
                layer.enabled: !Demo.reveals(fileRow.modelData.path)
                layer.effect: DemoBlur {}
            }

            Text {
                id: fileSize

                anchors.right: parent.right
                anchors.verticalCenter: parent.verticalCenter
                text: fileRow.modelData.size > 0 ? Files.formatSize(fileRow.modelData.size) : ""
                font.family: Theme.font
                font.pixelSize: Theme.fs(12)
                color: Theme.inkDim
                renderType: Theme.textRendering
            }
        }
    }
}
