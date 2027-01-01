pragma Singleton

// Monitors and Logitech devices as one set of controls by key ("monitor:<name>" or the device's id), read before they are used and written through their own services.
import QtQuick
import Quickshell
import qs.services.display
import qs.services.peripherals

Singleton {
    id: root

    // Those that can take a write now: monitors read in full, devices awake.
    readonly property var targets: collect(m => m.available && m.store.scanned, d => d.online)
    // Those with values to save: a sleeping device keeps its last ones.
    readonly property var known: collect(m => m.available && m.store.scanned, d => true)
    readonly property var present: Ddc.monitors.filter(m => m.available).map(m => "monitor:" + m.name).concat(adjustable.filter(d => d.online).map(d => d.deviceId))

    // A keyboard has nothing to save.
    readonly property var adjustable: Peripherals.devices.filter(d => d.kind !== "keyboard")

    property var waiting: []
    property int waited: 0

    function collect(monitor, device) {
        const out = {};
        for (const m of Ddc.monitors.filter(monitor))
            out["monitor:" + m.name] = m.controls;
        for (const d of adjustable.filter(device))
            out[d.deviceId] = d.controls;
        return out;
    }

    function write(writes) {
        for (const w of writes) {
            if (w.key.startsWith("monitor:"))
                Ddc.monitors.find(m => "monitor:" + m.name === w.key)?.setControl(w.id, w.value);
            else
                Peripherals.device(w.key)?.set(w.id, w.value);
        }
    }

    // Runs `then` once every monitor that answers has been read (15 s at most).
    function read(then) {
        Ddc.ensure();
        Ddc.monitors.forEach(m => m.readAll());
        waiting = waiting.concat([then]);
        waited = 0;
        poll.start();
    }

    function unread() {
        return Ddc.monitors.filter(m => m.available && (m.busy || !m.store.scanned));
    }

    function tick() {
        const due = !Ddc.ready || Ddc.paused || unread().length > 0;
        if (due && ++waited < 150) {
            unread().filter(m => !m.busy).forEach(m => m.readAll());
            return;
        }
        poll.stop();
        const run = waiting;
        waiting = [];
        run.forEach(then => then());
    }

    Timer {
        id: poll

        interval: 100
        repeat: true
        onTriggered: root.tick()
    }
}
