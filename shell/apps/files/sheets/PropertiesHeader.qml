// Header of the properties sheet: thumbnail, name and item count of a folder.
import QtQuick
import qs.apps.files.widgets
import qs.services.state
import qs.services.demo

// `info` is the stat of the file or folder; `veiled` blurs the name in demo mode.
Row {
    id: head

    property var info: null
    property bool veiled: false

    spacing: 14

    FileThumb {
        width: 56
        height: 56
        entry: head.info
    }
    Column {
        width: parent.width - 70
        anchors.verticalCenter: parent.verticalCenter
        spacing: 3

        Text {
            width: parent.width
            text: head.info ? head.info.name : ""
            wrapMode: Text.WrapAnywhere
            maximumLineCount: 2
            elide: Text.ElideRight
            font.family: Theme.font
            font.pixelSize: Theme.fs(16)
            font.weight: Font.Bold
            color: Theme.ink
            renderType: Theme.textRendering
            layer.enabled: head.veiled
            layer.effect: DemoBlur {}
        }
        Text {
            text: head.info && head.info.dir && head.info.items >= 0 ? head.info.items + (head.info.items === 1 ? " item" : " items") : ""
            visible: text !== ""
            font.family: Theme.font
            font.pixelSize: Theme.fs(12)
            color: Theme.inkDim
            renderType: Theme.textRendering
        }
    }
}
