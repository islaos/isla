// The Bluetooth tile: the adapter's power (BlueZ through Quickshell.Bluetooth) and how many devices are connected; its chevron opens the Bluetooth page.
import QtQuick
import qs.services.state
import qs.services.system

// Left out without an adapter.
TileDef {
    readonly property var adapter: SystemStatus.adapter
    readonly property int connected: on ? adapter.devices.values.filter(d => d.connected).length : 0

    key: "bluetooth"
    title: qsTrId("control.bluetoothTile.bluetooth")
    available: adapter !== null
    on: SystemStatus.bluetoothOn
    glyph: on ? Theme.glyph.bluetooth : Theme.glyph.bluetoothOff
    state: !on ? qsTrId("control.bluetoothTile.off") : connected > 0 ? qsTrId("control.bluetoothTile.nConnected", connected) : qsTrId("control.bluetoothTile.on")
    detailLabel: qsTrId("control.bluetoothTile.bluetoothSettings")
    settingsSection: "bluetooth"

    function toggle() {
        if (adapter)
            adapter.enabled = !adapter.enabled;
    }

    function detail(view) {
        view.go("bluetooth");
    }
}
