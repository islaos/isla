// The Bluetooth tile: the adapter's power (BlueZ through Quickshell.Bluetooth) and how many devices are connected; its chevron opens the Bluetooth page.
import QtQuick
import qs.services.state
import qs.services.system

// Left out without an adapter.
TileDef {
    readonly property var adapter: SystemStatus.adapter
    readonly property int connected: on ? adapter.devices.values.filter(d => d.connected).length : 0

    key: "bluetooth"
    title: qsTr("Bluetooth")
    available: adapter !== null
    on: SystemStatus.bluetoothOn
    glyph: on ? Theme.glyph.bluetooth : Theme.glyph.bluetoothOff
    state: !on ? qsTr("Off") : connected > 0 ? qsTr("%n connected", "", connected) : qsTr("On")
    detailLabel: qsTr("Bluetooth settings")
    settingsSection: "bluetooth"

    function toggle() {
        if (adapter)
            adapter.enabled = !adapter.enabled;
    }

    function detail(view) {
        view.go("bluetooth");
    }
}
