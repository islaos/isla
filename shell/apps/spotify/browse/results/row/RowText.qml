// Title (with the explicit badge) and subtitle of an item row, at x 60.
import QtQuick
import qs.ui
import qs.services.state
import "../../../service/rows/words.js" as Words

Column {
    id: root

    property var row: ({})
    property bool playing: false
    property bool lit: false

    x: 60
    y: 7
    spacing: 1

    Row {
        width: parent.width
        spacing: 6

        Rectangle {
            id: explicitBadge

            anchors.verticalCenter: parent.verticalCenter
            visible: root.row.explicit === true
            width: 15
            height: 15
            radius: 3
            color: Theme.inkDim

            Text {
                anchors.centerIn: parent
                text: "E"
                font.family: Theme.font
                font.pixelSize: Theme.fs(10)
                font.weight: Font.Bold
                color: Theme.sheet
                renderType: Theme.textRendering
            }
        }
        Text {
            width: parent.width - (explicitBadge.visible ? 21 : 0)
            elide: Text.ElideRight
            text: Words.of(root.row, "title") // i18n: not text
            font.family: Theme.font
            font.pixelSize: Theme.fs(14)
            height: 18
            verticalAlignment: Text.AlignVCenter
            color: root.playing ? Theme.accent : Theme.ink
            renderType: Theme.textRendering
        }
    }
    Text {
        width: parent.width
        elide: Text.ElideRight
        text: Words.of(root.row, "subtitle") // i18n: not text
        font.family: Theme.font
        font.pixelSize: Theme.fs(13)
        height: 16
        verticalAlignment: Text.AlignVCenter
        color: root.lit ? Theme.ink : Theme.inkDim
        renderType: Theme.textRendering
    }
}
