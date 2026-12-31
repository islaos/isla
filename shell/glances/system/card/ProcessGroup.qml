pragma ComponentBehavior: Bound

// The System card's top processes: the four busiest apps by CPU with their memory, under a "Top processes, CPU, Memory" header.
import QtQuick
import qs.control.states
import qs.services.desktop
import qs.services.sampler
import qs.services.state
import "icons.js" as Icons

// HANDOFF slice 6: columns 1fr, 56, 72, 12 apart; rows 36 tall with the
// app's 20 px icon, its name 13 and the values right aligned (in 56 and
// 72 px boxes, tabular). The helper groups processes by name and refreshes
// them every 2 s; until its first list the rows' place shows the loading
// bar. Four rows always: the list changing updates them, never rebuilds.
// Icons are the Isla theme's apps (AppIcons), cached by name (icons.js):
// a lookup of a name the theme lacks walks every icon directory, and
// processes come and go every refresh, so other names get their initial.
Block {
    id: group

    readonly property var list: Sampler.processes

    function iconFor(name) {
        return Icons.get(name, n => AppIcons.lookup([n]));
    }

    topPadding: 4
    sidePadding: 12
    bottomPadding: 8

    Column {
        width: parent.width

        Item {
            width: parent.width
            height: 32

            Text {
                x: 4
                anchors.verticalCenter: parent.verticalCenter
                text: qsTrId("glances.processGroup.topProcesses")
                font: head.font
                color: Theme.inkDim
                renderType: Theme.textRendering
            }
            Text {
                x: parent.width - 4 - 72 - 12 - width
                width: 56
                anchors.verticalCenter: parent.verticalCenter
                horizontalAlignment: Text.AlignRight
                text: "CPU" // i18n: not text
                font: head.font
                color: Theme.inkDim
                renderType: Theme.textRendering
            }
            Text {
                id: head

                x: parent.width - 4 - width
                width: 72
                anchors.verticalCenter: parent.verticalCenter
                horizontalAlignment: Text.AlignRight
                text: qsTrId("glances.processGroup.memory")
                font.family: Theme.font
                font.pixelSize: Theme.fs(12)
                font.weight: Font.Bold
                color: Theme.inkDim
                renderType: Theme.textRendering
            }
        }

        // The four rows' place while the first list comes (4 x 36), the
        // bar centred in it: the card never grows when the list arrives.
        Item {
            width: parent.width
            height: 4 * 36
            visible: group.list === null

            LoadingBar {
                x: 4
                width: parent.width - 8
                anchors.verticalCenter: parent.verticalCenter
                label: qsTrId("glances.processGroup.loading")
            }
        }

        Repeater {
            model: group.list === null ? 0 : 4

            delegate: ProcessRow {
                required property int index

                width: parent.width
                process: group.list ? group.list[index] ?? null : null
                icon: group.iconFor(name)
            }
        }
    }
}
