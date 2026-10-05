pragma Singleton

import QtQuick
import Quickshell
import Quickshell.Bluetooth
import Quickshell.Networking
import Quickshell.Services.Pipewire
import Quickshell.Services.SystemTray

// Live status for the island's indicators, reduced to what the views draw:
// a glyph, an on/off state and a one-line description per subsystem.
Singleton {
    id: root

    // Network: wired beats Wi-Fi when both are up.
    readonly property var wired: Networking.devices.values.find(d => d.type === DeviceType.Wired && d.connected) ?? null
    readonly property var wifi: Networking.devices.values.find(d => d.type === DeviceType.Wifi) ?? null
    readonly property var wifiNetwork: wifi ? (wifi.networks.values.find(n => n.connected) ?? null) : null
    readonly property bool online: wired !== null || wifiNetwork !== null
    readonly property string networkGlyph: wired ? Theme.glyph.ethernet : (wifiNetwork ? Theme.glyph.wifi : Theme.glyph.wifiOff)
    readonly property string networkLabel: wired ? "Wired" : (wifiNetwork ? wifiNetwork.name : "Offline")

    // Audio: the default sink, tracked so its volume stays live.
    readonly property var sink: Pipewire.defaultAudioSink
    readonly property bool audioReady: sink !== null && sink.audio !== null
    readonly property real volume: audioReady ? sink.audio.volume : 0
    readonly property bool muted: audioReady && sink.audio.muted
    readonly property string volumeGlyph: !audioReady || muted || volume <= 0.001 ? Theme.glyph.volumeOff
        : volume < 0.34 ? Theme.glyph.volumeLow
        : volume < 0.67 ? Theme.glyph.volumeMedium
        : Theme.glyph.volumeHigh
    readonly property string volumeLabel: !audioReady ? "No output" : muted ? "Muted" : Math.round(volume * 100) + "%"

    // Bluetooth: on/off, plus the first connected device.
    readonly property var adapter: Bluetooth.defaultAdapter
    readonly property bool bluetoothOn: adapter !== null && adapter.enabled
    readonly property var bluetoothDevice: bluetoothOn ? (adapter.devices.values.find(d => d.connected) ?? null) : null
    readonly property string bluetoothGlyph: !bluetoothOn ? Theme.glyph.bluetoothOff : (bluetoothDevice ? Theme.glyph.bluetoothConnected : Theme.glyph.bluetooth)
    readonly property string bluetoothLabel: !bluetoothOn ? "Bluetooth off" : (bluetoothDevice ? bluetoothDevice.name : "Bluetooth on")

    readonly property var trayItems: SystemTray.items.values
    readonly property bool trayNeedsAttention: trayItems.some(i => i.status === Status.NeedsAttention)

    PwObjectTracker {
        objects: root.sink ? [root.sink] : []
    }
}
