// The System card's network group: the interface, the down and up rates, and both rates' graphs laid over each other.
import QtQuick
import qs.control.states
import qs.glances.system.parts
import qs.services.sampler
import qs.services.state
import qs.ui
import "../format.js" as Format

// HANDOFF slice 6: padding 14 16 16, 12 between; `swapVertical`,
// "Network" and the interface dim; down (`arrowDown`, accent) and up
// (`arrowUp`, attention) 20 apart in 8.4 ch boxes; two 32 tall graphs on
// one scale (never under 1 Mb/s), down over the accent at 16%, up over
// the attention at 10%.
Block {
    id: group

    readonly property var net: Sampler.network
    readonly property bool loading: net === null
    // Both rates on one scale.
    readonly property real ceiling: Format.ceiling(Math.max(Sampler.rxHistory.peak, Sampler.txHistory.peak), 125000)

    Column {
        width: parent.width
        spacing: 12

        Row {
            width: parent.width
            spacing: 8

            Glyph {
                anchors.verticalCenter: parent.verticalCenter
                size: 16
                color: Theme.inkDim
                text: Theme.glyph.swapVertical
            }
            Text {
                id: title

                anchors.verticalCenter: parent.verticalCenter
                text: qsTrId("glances.networkGroup.network")
                font.family: Theme.font
                font.pixelSize: Theme.fs(13)
                font.weight: Font.Bold
                color: Theme.ink
                renderType: Theme.textRendering
            }
            Text {
                anchors.verticalCenter: parent.verticalCenter
                width: parent.width - title.width - 40
                elide: Text.ElideRight
                text: !group.net || group.net.iface === "" ? "" : group.net.hidden > 0 ? qsTrId("glances.networkGroup.bridgesHidden").arg(group.net.iface) : group.net.iface
                font.family: Theme.font
                font.pixelSize: Theme.fs(12)
                color: Theme.inkDim
                renderType: Theme.textRendering
            }
        }

        Row {
            spacing: 20

            Rate {
                glyph: Theme.glyph.arrowDown
                tone: Theme.accent
                text: Format.rate(group.net?.rx)
            }
            Rate {
                glyph: Theme.glyph.arrowUp
                tone: Theme.attention
                text: Format.rate(group.net?.tx)
            }
        }

        Item {
            width: parent.width
            height: 32

            LoadingBar {
                anchors.verticalCenter: parent.verticalCenter
                width: parent.width
                visible: group.loading
                label: qsTrId("glances.networkGroup.loading")
            }
            GraphSlot {
                anchors.fill: parent
                history: Sampler.rxHistory
                ceiling: group.ceiling
                lineColor: Theme.accent
                fillColor: Qt.alpha(Theme.accent, 0.16)
            }
            GraphSlot {
                anchors.fill: parent
                history: Sampler.txHistory
                ceiling: group.ceiling
                lineColor: Theme.attention
                fillColor: Qt.alpha(Theme.attention, 0.1)
            }
        }
    }

    component Rate: Row {
        property alias glyph: arrow.text
        property alias tone: arrow.color
        property alias text: value.text

        spacing: 4

        Glyph {
            id: arrow

            anchors.verticalCenter: parent.verticalCenter
            size: 14
        }
        LiveText {
            id: value

            anchors.verticalCenter: parent.verticalCenter
            chars: 8.4
            align: Text.AlignLeft
        }
    }
}
