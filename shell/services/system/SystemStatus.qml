pragma Singleton

// Live network, volume, microphone and Bluetooth status, reduced to glyphs, states and short text, plus volume and mic steps.

import QtQuick
import Quickshell
import Quickshell.Bluetooth
import Quickshell.Networking
import Quickshell.Services.Pipewire
import Quickshell.Services.SystemTray
import qs.services.audio
import qs.services.network
import qs.services.state
import "../bluetooth/names.js" as Names

// Live status for the island's indicators, reduced to what the views draw:
// a glyph, an on/off state and a one-line description per subsystem.
Singleton {
    id: root

    // Network: wired beats Wi-Fi when both are up.
    readonly property var wired: Networking.devices.values.find(d => d.type === DeviceType.Wired && d.connected) ?? null
    readonly property var wifi: Networking.devices.values.find(d => d.type === DeviceType.Wifi) ?? null
    readonly property var wifiNetwork: wifi ? (wifi.networks.values.find(n => n.connected) ?? null) : null
    readonly property bool online: wired !== null || wifiNetwork !== null
    readonly property string networkGlyph: wired ? Theme.glyph.lan : (wifiNetwork ? Theme.glyph.wifi : Theme.glyph.wifiOff)
    readonly property string networkLabel: wired ? qsTrId("system.systemStatus.wired") : (wifiNetwork ? wifiNetwork.name : qsTrId("system.systemStatus.offline"))
    // "Wired, 1 Gb/s": NetworkManager's link speed when it knows it.
    readonly property string networkCaption: {
        const rate = wired ? Networks.speed(wired.linkSpeed ?? 0) : "";
        return rate ? networkLabel + ", " + rate : networkLabel;
    }

    // Audio: the default sink, tracked so its volume stays live.
    readonly property var sink: Pipewire.defaultAudioSink
    readonly property bool audioReady: sink !== null && sink.audio !== null
    readonly property real volume: audioReady ? sink.audio.volume : 0
    readonly property bool muted: audioReady && sink.audio.muted
    readonly property string volumeGlyph: !audioReady || muted || volume <= 0.001 ? Theme.glyph.volumeOff : volume < 0.34 ? Theme.glyph.volumeLow : volume < 0.67 ? Theme.glyph.volumeMedium : Theme.glyph.volumeHigh
    readonly property string volumeLabel: !audioReady ? qsTrId("system.systemStatus.noOutput") : muted ? qsTrId("system.systemStatus.muted") : Math.round(volume * 100) + "%"

    // `level` moved by `steps` 5% notches, snapped to the grid. Down from
    // over 100% (another app's boost) it steps from where it is; up it
    // never passes 100%, or the level it already had above it.
    function stepped(level, steps) {
        const next = Math.round((level + 0.05 * steps) * 20) / 20;
        return Math.max(0, Math.min(Math.max(1, level), next));
    }

    // Moves the default sink by `steps` notches. Turning it up unmutes.
    function stepVolume(steps) {
        if (!audioReady || steps === 0)
            return;
        sink.audio.volume = stepped(volume, steps);
        if (steps > 0 && muted)
            sink.audio.muted = false;
    }

    function toggleMute() {
        if (audioReady)
            sink.audio.muted = !muted;
    }

    // A slider's level for the default sink; moving it unmutes.
    function setVolume(level) {
        if (!audioReady)
            return;
        sink.audio.volume = Math.max(0, Math.min(1, level));
        if (muted && level > 0)
            sink.audio.muted = false;
    }

    // Audio in: the default source, tracked like the sink, for the mic
    // keys, its OSD and the muted mark on the resting pill.
    readonly property var source: Pipewire.defaultAudioSource
    readonly property bool micReady: source !== null && source.audio !== null
    readonly property real micVolume: micReady ? source.audio.volume : 0
    readonly property bool micMuted: micReady && source.audio.muted
    readonly property string micName: micReady ? (source.description || source.nickname || source.name) : qsTrId("system.systemStatus.noMicrophone")
    // Apps recording a microphone now. Read from startup, which keeps
    // Captures counting from when each capture began.
    readonly property int capturing: Captures.streams.length

    // The same notches for the default source.
    function stepMic(steps) {
        if (!micReady || steps === 0)
            return;
        source.audio.volume = stepped(micVolume, steps);
        if (steps > 0 && micMuted)
            source.audio.muted = false;
    }

    function toggleMic() {
        if (micReady)
            source.audio.muted = !micMuted;
    }

    // The IPC's volume and mic keys: `action` is up, down or mute; the OSD
    // shows even when nothing changed (already at 100%). Prints the level.
    function volumeKey(action) {
        if (action === "up" || action === "down")
            stepVolume(action === "up" ? 1 : -1);
        else if (action === "mute")
            toggleMute();
        else
            return "volume is up, down or mute"; // i18n: not text
        Osd.show("volume");
        // For scripts: English whatever the language.
        return !audioReady ? "No output" : muted ? "Muted" : Math.round(volume * 100) + "%"; // i18n: not text
    }

    function micKey(action) {
        if (action === "up" || action === "down")
            stepMic(action === "up" ? 1 : -1);
        else if (action === "mute")
            toggleMic();
        else
            return "mic is mute, up or down"; // i18n: not text
        Osd.show("mic");
        return !micReady ? "No microphone" : micMuted ? "Muted" : Math.round(micVolume * 100) + "%"; // i18n: not text
    }

    // Bluetooth: on/off, plus the first connected device.
    readonly property var adapter: Bluetooth.defaultAdapter
    readonly property bool bluetoothOn: adapter !== null && adapter.enabled
    readonly property var bluetoothDevice: bluetoothOn ? (adapter.devices.values.find(d => d.connected) ?? null) : null
    readonly property string bluetoothGlyph: !bluetoothOn ? Theme.glyph.bluetoothOff : (bluetoothDevice ? Theme.glyph.bluetoothConnected : Theme.glyph.bluetooth)
    readonly property string bluetoothLabel: !bluetoothOn ? qsTrId("system.systemStatus.bluetoothOff") : (bluetoothDevice ? Names.safe(bluetoothDevice.name) : qsTrId("system.systemStatus.bluetoothOn"))

    readonly property var trayItems: SystemTray.items.values
    readonly property bool trayNeedsAttention: trayItems.some(i => i.status === Status.NeedsAttention)

    PwObjectTracker {
        objects: [root.sink, root.source].filter(n => n !== null)
    }
}
