pragma ComponentBehavior: Bound

// Isla Viewer's keyboard help (?): every key the viewer takes and what it does, for pictures and for videos, on an overlay card over the well.
import QtQuick
import QtQuick.Effects
import qs.apps.files
import qs.apps.viewer.parts
import qs.services.state

// An `overlay` card, radius 22, padding 16, the island's shadow; two
// groups ("All files", then "Pictures" or "Videos" for the file shown),
// rows 28 tall: the keys as KeyCaps in `ink` at 16%, 8 apart, then what
// they do, 13. Esc or ? closes it.
Rectangle {
    id: help

    property bool video: false

    readonly property var common: [[["Left", "Right"], qsTrId("viewer.keysHelp.previousNextFile")], [["Home", "End"], qsTrId("viewer.keysHelp.firstLastFile")], [["Ctrl+C"], qsTrId("viewer.keysHelp.copy")], [["F"], Files.appOff ? qsTrId("viewer.keysHelp.showInFolder") : qsTrId("viewer.keysHelp.showInIslaFiles")], [["Delete"], qsTrId("viewer.keysHelp.moveToTrash")], [["Ctrl+Z"], qsTrId("viewer.keysHelp.undoMoveToTrash")], [["I"], qsTrId("viewer.keysHelp.info")], [["S"], qsTrId("viewer.keysHelp.pinTheFolderStrip")], [["Esc"], qsTrId("viewer.keysHelp.close")]] // i18n: not text
    readonly property var pictures: [[["+", "-"], qsTrId("viewer.keysHelp.zoomInOut")], [["0", "1"], qsTrId("viewer.keysHelp.fit100")], [["Page Up", "Page Down"], qsTrId("viewer.keysHelp.previousNextFileWhileZoomed")], [[qsTrId("viewer.keysHelp.arrows")], qsTrId("viewer.keysHelp.moveAroundWhileZoomed")], [["E"], qsTrId("viewer.keysHelp.editInAnnotate")]] // i18n: not text
    readonly property var videos: [[["Space", "K"], qsTrId("viewer.keysHelp.playOrPause")], [["J", "L"], qsTrId("viewer.keysHelp.backForward5S")], [["Up", "Down"], qsTrId("viewer.keysHelp.volume")], [["M"], qsTrId("viewer.keysHelp.mute")], [["R"], qsTrId("viewer.keysHelp.loop")], [["[", "]"], qsTrId("viewer.keysHelp.slowerFaster")]] // i18n: not text

    width: columns.implicitWidth + 32
    height: columns.implicitHeight + 32
    radius: 22
    color: Theme.overlay

    Accessible.role: Accessible.Dialog
    Accessible.name: qsTrId("viewer.keysHelp.keyboardShortcuts")

    RectangularShadow {
        anchors.fill: parent
        z: -1
        radius: 22
        blur: 32
        offset.y: 12
        color: Theme.shadow
    }

    component Group: Column {
        id: group

        property string title
        property var rows: []

        spacing: 0

        Text {
            height: 28
            verticalAlignment: Text.AlignVCenter
            text: group.title
            font.family: Theme.font
            font.pixelSize: Theme.fs(11)
            color: Theme.inkDim
            renderType: Theme.textRendering
        }
        Repeater {
            model: group.rows

            delegate: Row {
                id: line

                required property var modelData

                height: 28
                spacing: 12

                Row {
                    anchors.verticalCenter: parent.verticalCenter
                    width: 152
                    spacing: 4

                    Repeater {
                        model: line.modelData[0]

                        delegate: KeyCap {
                            required property string modelData

                            key: modelData
                            ink: Theme.ink
                        }
                    }
                }
                Text {
                    anchors.verticalCenter: parent.verticalCenter
                    text: line.modelData[1]
                    font.family: Theme.font
                    font.pixelSize: Theme.fs(13)
                    color: Theme.ink
                    renderType: Theme.textRendering
                }
            }
        }
    }

    Row {
        id: columns

        x: 16
        y: 16
        spacing: 24

        Group {
            title: qsTrId("viewer.keysHelp.allFiles")
            rows: help.common
        }
        Group {
            title: help.video ? qsTrId("viewer.keysHelp.videos") : qsTrId("viewer.keysHelp.pictures")
            rows: help.video ? help.videos : help.pictures
        }
    }
}
