// The places column's foot: the file system's (or the Drive account's) free space with a usage bar and, on an account, its legend.
import QtQuick
import qs.apps.files
import qs.services.state
import qs.ui

// The mock's Usage (Sidebar.jsx): the line in `ink` at 12, a 4 px bar on
// `fill` with Drive's part in the accent and Gmail and Photos' in
// `warning`, and a legend of 6 px dots in `inkDim` at 11. A folder on this
// disk has no split by category, so its bar is one accent run (what is
// used) and it has no legend.
Column {
    id: foot

    property var account: null
    property real free: 0
    property real total: 0

    readonly property real usedPart: total > 0 ? (account ? account.used || 0 : total - free) / total : 0
    readonly property real otherPart: account && total > 0 ? (account.other || 0) / total : 0

    spacing: 7
    Accessible.role: Accessible.StaticText
    Accessible.name: Files.formatSize(free) + " free of " + Files.formatSize(total) + (account ? ", Drive " + Files.formatSize(account.used || 0) + ", Mail and photos " + Files.formatSize(account.other || 0) : "")

    Text {
        width: parent.width
        text: Files.formatSize(foot.free) + " free of " + Files.formatSize(foot.total)
        elide: Text.ElideRight
        font.family: Theme.font
        font.pixelSize: Theme.fs(12)
        color: Theme.ink
        renderType: Theme.textRendering
    }
    Rectangle {
        width: parent.width
        height: 4
        radius: 2
        color: Theme.fill
        clip: true

        Row {
            height: parent.height

            Rectangle {
                width: parent.parent.width * foot.usedPart
                height: parent.height
                color: Theme.accent
            }
            Rectangle {
                width: parent.parent.width * foot.otherPart
                height: parent.height
                color: Theme.warning
            }
        }
    }
    Row {
        visible: foot.account !== null
        spacing: 12

        Repeater {
            model: [["Drive", Theme.accent], ["Mail and photos", Theme.warning]]

            Row {
                id: legend

                required property var modelData

                spacing: 5

                Rectangle {
                    anchors.verticalCenter: parent.verticalCenter
                    width: 6
                    height: 6
                    radius: 3
                    color: legend.modelData[1]
                }
                Text {
                    text: legend.modelData[0]
                    font.family: Theme.font
                    font.pixelSize: Theme.fs(11)
                    color: Theme.inkDim
                    renderType: Theme.textRendering
                }
            }
        }
    }
}
