// Pending in the pill: a bell, the count on an accent badge and the word, 32 tall.
import QtQuick
import qs.glances.kit
import qs.services.island
import qs.services.state
import qs.ui

// SPEC 5 Pending: 32 / 16, padding 0 14, gap 8 (the word 3 px closer to
// the badge): the accent bell 15, the badge 18 tall (radius 9, 11 bold on
// the accent), "pending" 14 bold. About 141 wide.
GlanceRow {
    id: row

    readonly property int count: Pending.count

    implicitWidth: 14 + line.implicitWidth + 14
    implicitHeight: 32

    Row {
        id: line

        x: 14
        anchors.verticalCenter: parent.verticalCenter
        spacing: 8

        Glyph {
            anchors.verticalCenter: parent.verticalCenter
            size: 15
            color: Theme.accent
            text: Theme.glyph.bell
        }

        Rectangle {
            anchors.verticalCenter: parent.verticalCenter
            width: Math.max(18, number.implicitWidth + 10)
            height: 18
            radius: 9
            color: Theme.accent

            Text {
                id: number

                anchors.centerIn: parent
                text: String(row.count)
                font.family: Theme.font
                font.pixelSize: Theme.fs(11)
                font.weight: Font.Bold
                font.features: {
                    "tnum": 1
                }
                color: Theme.inkOnAccent
                renderType: Theme.textRendering
            }
        }

        // The word sits 3 px closer to the badge than the row's gap.
        Item {
            anchors.verticalCenter: parent.verticalCenter
            width: word.implicitWidth - 3
            height: word.implicitHeight

            Text {
                id: word

                x: -3
                text: qsTr("pending", "after a count badge", row.count)
                font.family: Theme.font
                font.pixelSize: Theme.fs(14)
                font.weight: Font.Bold
                color: Theme.ink
                renderType: Theme.textRendering
            }
        }
    }
}
