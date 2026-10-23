// The Bluetooth tile: the adapter's power (BlueZ through Quickshell.Bluetooth) and how many devices are connected.
import QtQuick
import qs.services.state
import qs.services.system

// Left out without an adapter. Until the Bluetooth page (slice 3), the
// chevron opens Noctalia's Bluetooth panel, as the panel's button did.
TileDef {
    readonly property var adapter: SystemStatus.adapter
    readonly property int connected: on ? adapter.devices.values.filter(d => d.connected).length : 0

    key: "bluetooth"
    title: "Bluetooth"
    available: adapter !== null
    on: SystemStatus.bluetoothOn
    glyph: on ? Theme.glyph.bluetooth : Theme.glyph.bluetoothOff
    state: !on ? "Off" : connected > 0 ? connected + " connected" : "On"
    detailLabel: "Bluetooth settings"

    function toggle() {
        if (adapter)
            adapter.enabled = !adapter.enabled;
    }

    function detail(view) {
        view.deck.close("action");
        IslaState.noctalia(["panel-toggle", "control-center", "bluetooth"]);
    }
}
