// The places column's foot: the file system's (or the Drive account's) free space with a usage bar and, on an account, its legend.
import QtQuick
import qs.apps.files
import qs.services.state
import qs.ui

Column {
    id: foot

    property var account: null
    property real free: 0
    property real total: 0

    spacing: 7

    Text {
        width: parent.width
        text: Files.formatSize(foot.free) + " free of " + Files.formatSize(foot.total)
        elide: Text.ElideRight
        font.family: Theme.font
        font.pixelSize: Theme.fs(11)
        color: Theme.inkFaint
        renderType: Theme.textRendering
    }
    // Used space; on an account Drive's part, then Gmail and Photos'.
    Rectangle {
        width: parent.width
        height: 4
        radius: 2
        color: Theme.fill
        clip: true

        Row {
            height: parent.height

            Rectangle {
                width: foot.total > 0 ? parent.parent.width * (foot.account ? (foot.account.used || 0) / foot.total : 1 - foot.free / foot.total) : 0
                height: parent.height
                radius: 2
                color: foot.account ? Theme.ink : Theme.inkDim
            }
            Rectangle {
                visible: foot.account !== null
                width: foot.account && foot.total > 0 ? parent.parent.width * (foot.account.other || 0) / foot.total : 0
                height: parent.height
                radius: 2
                color: Theme.inkFaint
            }
        }
    }
    Repeater {
        model: foot.account ? [["Drive ", foot.account.used, Theme.ink], ["Gmail and Photos ", foot.account.other, Theme.inkFaint]] : []

        Row {
            id: legend

            required property var modelData

            spacing: 6

            Rectangle {
                anchors.verticalCenter: parent.verticalCenter
                width: 8
                height: 8
                radius: 2
                color: legend.modelData[2]
            }
            Text {
                text: legend.modelData[0] + Files.formatSize(legend.modelData[1] || 0)
                font.family: Theme.font
                font.pixelSize: Theme.fs(11)
                color: Theme.inkFaint
                renderType: Theme.textRendering
            }
        }
    }
}
