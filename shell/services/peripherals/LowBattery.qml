pragma Singleton

// The low battery warning: once per discharge per device (kept in the state dir), held over a fullscreen game, one at a time.
import QtQuick
import Quickshell
import Quickshell.Hyprland
import Quickshell.Io
import qs.services.games
import qs.services.island
import qs.services.state

// A device is warned when its warning shows, not when it queues; charging
// or 25% or more clears it, so 15/16 jitter cannot repeat it.
Singleton {
    id: root

    readonly property int threshold: 15
    readonly property int rearm: 25
    property bool loaded: false
    readonly property var warned: store.warned
    readonly property var next: !loaded ? null : DeviceBattery.devices.find(d => d.online && !d.charging && d.percent <= threshold && !warned[d.deviceId]) ?? null
    readonly property var recovered: DeviceBattery.devices.filter(d => d.online && (d.charging || d.percent >= rearm)).map(d => d.deviceId)
    readonly property bool fullscreen: Hyprland.focusedMonitor?.activeWorkspace?.hasFullscreen ?? false
    // The games watch is held only while a warning waits on a fullscreen window; `known` once it had time to answer.
    readonly property bool watching: next !== null && fullscreen
    property bool known: false

    onRecoveredChanged: forget()
    onLoadedChanged: forget()
    onWatchingChanged: {
        known = false;
        if (watching) {
            Games.hold();
            answer.restart();
        } else {
            Games.release();
        }
    }

    function forget() {
        if (!loaded)
            return;
        for (const deck of Decks.all)
            for (const t of deck.temps.list)
                if (t.id === "lowbattery" && recovered.includes(t.data.device))
                    deck.temps.gone(t.key);
        if (!recovered.some(id => warned[id]))
            return;
        // QML's engine has no Object.fromEntries.
        const kept = Object.assign({}, warned);
        for (const id of recovered)
            delete kept[id];
        store.warned = kept;
    }

    function flush() {
        const device = next;
        const deck = Decks.focused();
        if (!device || fullscreen && (!known || Games.running.length > 0))
            return;
        if (!deck || !deck.temps.passive || deck.moving || Decks.all.some(d => d.temps.list.some(t => t.id === "lowbattery")))
            return;
        store.warned = Object.assign({}, warned, {
            [device.deviceId]: true
        });
        deck.temps.arrive({
            key: "lowbattery:" + device.deviceId,
            id: "lowbattery",
            kind: "temp",
            data: {
                device: device.deviceId,
                kind: device.kind,
                percent: device.percent
            },
            dwell: 8000,
            spoken: qsTrId("glances.lowBatteryRow.spoken").arg(DeviceBattery.kindName(device.kind)).arg(device.percent)
        });
    }

    Timer {
        interval: 500
        repeat: true
        running: root.next !== null
        onTriggered: root.flush()
    }

    Timer {
        id: answer

        interval: 1500
        onTriggered: root.known = true
    }

    // Not peripherals.json: isla-system owns that one.
    FileView {
        path: IslaState.stateDir + "/battery-warned.json"
        printErrors: false
        onLoaded: root.loaded = true
        onLoadFailed: root.loaded = true
        onAdapterUpdated: writeAdapter()
        adapter: root.store
    }

    // Typed var: qmllint cannot see JsonAdapter's own properties.
    readonly property var store: JsonAdapter {
        property var warned: ({})
    }
}
