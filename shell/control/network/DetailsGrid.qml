pragma ComponentBehavior: Bound

// The connected network's details: signal, security, IP address, gateway, DNS and speed in two columns, then Forget network and Disconnect.
import QtQuick
import qs.control.parts
import qs.services.network
import qs.services.state

// HANDOFF "Slice 2": 2 columns, gaps 12 and 16, padding 4 12 8 48; label
// 11 faint over the value 13, 4 apart. The buttons (quiet) sit right,
// under it, padding 0 12 12. Numbers use tabular digits; a value nmcli has
// not answered yet reads "" and keeps its line.
Column {
    id: grid

    required property var net
    // A NetDetails with this network's device.
    required property var details
    // The hub keys' focused stop here: "forget", "disconnect" or "".
    property string focusKey

    signal forgetRequested
    signal disconnectRequested

    readonly property var cells: [[qsTrId("control.detailsGrid.signal"), Math.round(net.signalStrength * 100) + "%" + (details.band ? ", " + details.band : "")], [qsTrId("control.detailsGrid.security"), Networks.security(net)], [qsTrId("control.detailsGrid.ipAddress"), details.address], [qsTrId("control.detailsGrid.gateway"), details.gateway], [qsTrId("control.detailsGrid.dns"), details.dns], [qsTrId("control.detailsGrid.speed"), details.speed]]

    Grid {
        x: 48
        width: grid.width - 48 - 12
        topPadding: 4
        bottomPadding: 8
        columns: 2
        rowSpacing: 12
        columnSpacing: 16

        Repeater {
            model: grid.cells

            delegate: Column {
                id: cell

                required property var modelData

                width: (grid.width - 48 - 12 - 16) / 2
                spacing: 4

                Text {
                    width: parent.width
                    elide: Text.ElideRight
                    text: cell.modelData[0]
                    font.family: Theme.font
                    font.pixelSize: Theme.fs(11)
                    color: Theme.inkFaint
                    renderType: Theme.textRendering
                }
                Text {
                    width: parent.width
                    elide: Text.ElideRight
                    text: cell.modelData[1]
                    textFormat: Text.PlainText
                    font.family: Theme.font
                    font.pixelSize: Theme.fs(13)
                    font.features: {
                        "tnum": 1
                    }
                    color: Theme.ink
                    renderType: Theme.textRendering
                }
            }
        }
    }

    Item {
        width: grid.width
        height: 36 + 12

        Row {
            anchors.right: parent.right
            anchors.rightMargin: 12
            spacing: 8

            PillButton {
                text: qsTrId("control.detailsGrid.forgetNetwork")
                focused: grid.focusKey === "forget"
                onClicked: grid.forgetRequested()
            }
            PillButton {
                text: qsTrId("control.detailsGrid.disconnect")
                focused: grid.focusKey === "disconnect"
                onClicked: grid.disconnectRequested()
            }
        }
    }
}
