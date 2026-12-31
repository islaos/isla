pragma ComponentBehavior: Bound

// A paired device's row in My devices: its glyph, name and state, the battery when it reports one; open, Forget device and Disconnect or Connect.
import QtQuick
import Quickshell.Bluetooth
import qs.control.parts
import qs.control.parts.battery
import qs.services.state
import qs.ui
import qs.ui.motion
import "../../services/bluetooth/bluetooth.js" as Words
import "../../services/bluetooth/names.js" as Names

// HANDOFF "Slice 3" and "Open row": the glyph in the accent and
// "Connected" in the accent while connected, else "Paired"; the battery
// (24 x 12 and the percentage) for a connected device that reports it.
// A click opens the row on the list spring (it snaps under reduced
// motion): the row's area gets `fill`, and the buttons sit right, 12 under
// the row, 12 in and 12 above the area's end. Connected: Forget device,
// Disconnect (quiet); paired: Forget device, Connect (primary).
Item {
    id: row

    required property var device
    required property var bt
    // The hub keys' focused stop in this row: "row", "forget", "action" or "".
    property string focusKey

    readonly property bool open: bt.openPath === device.dbusPath
    readonly property int link: device.state
    readonly property bool connected: device.connected
    // Neither connected nor on the way there or back.
    readonly property bool idle: !connected && link !== BluetoothDeviceState.Connecting && link !== BluetoothDeviceState.Disconnecting
    readonly property string line: link === BluetoothDeviceState.Connecting ? qsTrId("control.deviceRow.connecting") : link === BluetoothDeviceState.Disconnecting ? qsTrId("control.deviceRow.disconnecting") : connected ? qsTrId("control.deviceRow.connected") : qsTrId("control.deviceRow.paired")

    width: parent ? parent.width : 0
    implicitHeight: head.implicitHeight + drop.value

    HoverFill {
        radius: 14
        color: Theme.fill
        on: row.open
    }

    ListRow {
        id: head

        glyph: Theme.glyph[Words.glyphKey(row.device.icon)]
        glyphColor: row.connected ? Theme.accent : Theme.ink
        title: Names.safe(row.device.name)
        sub: row.line
        subColor: row.idle ? Theme.inkDim : Theme.accent
        trailing: row.connected && row.device.batteryAvailable ? battery : null
        hoverable: !row.open
        focused: row.focusKey === "row"
        onClicked: row.bt.press(row.device)
    }

    Component {
        id: battery

        BatteryMark {
            level: row.device.battery
        }
    }

    Item {
        y: head.height
        width: parent.width
        height: drop.value
        clip: true
        visible: height > 0.5

        Spring {
            id: drop

            target: row.open ? 12 + 36 + 12 : 0
            response: 0.3
            dampingFraction: 0.82
            epsilon: 0.5
            window: row.Window.window
        }

        Row {
            y: 12
            anchors.right: parent.right
            anchors.rightMargin: 12
            spacing: 8

            PillButton {
                text: qsTrId("control.deviceRow.forgetDevice")
                focused: row.focusKey === "forget"
                onClicked: row.bt.forget(row.device)
            }
            PillButton {
                text: row.connected ? qsTrId("control.deviceRow.disconnect") : qsTrId("control.deviceRow.connect")
                primary: !row.connected
                focused: row.focusKey === "action"
                onClicked: row.connected ? row.bt.disconnect(row.device) : row.bt.connect(row.device)
            }
        }
    }
}
