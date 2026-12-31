// One monitor over DDC/CI: its bus from Ddc's detect, its brightness in percent with the steps and writes behind it, and its other controls.
import QtQuick
import qs.services.core.controls
import qs.services.display.ddc
import "ddc.js" as Parse

// ANALYSIS "Brightness (DDC/CI)". `value` is the target (0 to 100 percent
// of the monitor's own maximum) the moment it is set, so a slider shows it
// while the write waits (MonitorWire: debounced, one in flight, last value
// wins). `known` says a level was read or set: 0% is a real level on many
// monitors, so an unread one is never taken for 0. A failed brightness
// write or read asks Ddc to detect again (a cached bus may have moved) once
// per set of screens; past that the monitor is `broken` (its slider
// disabled) until a detect finds it answering or a user action's command
// succeeds. Another control's failed write only brings its old value back
// (`failed`).
QtObject {
    id: mon

    required property string name
    required property var ddc

    readonly property var display: ddc.displays[name] ?? null
    readonly property int bus: display ? display.bus : -1
    // The detect found it answering DDC/CI.
    readonly property bool answers: display !== null && display.ok && !ddc.helperLost
    // It answers and is not failing since (`broken`).
    readonly property bool available: answers && !broken
    // The level was read (or set) at least once; `value` means nothing
    // before.
    readonly property bool known: !broken && reading !== null
    readonly property var reading: store.shown.brightness ?? null
    readonly property int max: reading ? reading.max : 100
    readonly property int value: reading ? Parse.percent(reading.value, max) : 0
    property bool broken: false
    // Every control by id (`store` also says whether a full read answered
    // and whether the last write failed).
    readonly property var controls: store.shown
    readonly property bool busy: wire.busy

    // Private: steps taken before the level was known (applied once read),
    // and a level asked for then (-1: none).
    property int early: 0
    property int asked: -1
    // When the level and every control were last read (ms since the epoch).
    property real readAt: 0
    property real scannedAt: 0

    // Before the first read the level waits for it (a slider is disabled
    // then; IPC `set` may come first). A broken monitor still takes a user
    // action: one attempt each, nothing retries on its own.
    function set(pct) {
        if (!answers)
            return;
        const level = Math.max(0, Math.min(100, Math.round(pct)));
        if (known) {
            write("brightness", Parse.raw(level, max));
            return;
        }
        asked = level;
        read();
    }

    function setControl(id, to) {
        if (answers && store.reported[id] !== undefined)
            write(id, to);
    }

    function write(id, to) {
        store.ask(id, to);
        wire.write(id, to);
    }

    // 5% up or down from the level; before the first read, from the level
    // that read finds (and nowhere if it finds none).
    function step(dir) {
        if (!answers)
            return;
        if (known) {
            set(Math.round((value + 5 * dir) / 5) * 5);
            return;
        }
        early += dir;
        read();
    }

    // The level from the monitor: views read it as they open, at most
    // once a minute (its own buttons may have moved it), a step before
    // the first level always.
    function read() {
        if (!answers || wire.queued("brightness") || (early === 0 && asked < 0 && Date.now() - readAt < 60000))
            return;
        readAt = Date.now();
        wire.read(false);
    }

    // Every control, for the Displays page: as often as the level.
    function readAll() {
        if (!answers || (store.scanned && Date.now() - scannedAt < 60000))
            return;
        readAt = Date.now();
        scannedAt = readAt;
        wire.read(true);
    }

    function readDone(all, ok, controls) {
        if (!ok || !controls.some(c => c.id === "brightness" && c.max > 0)) {
            early = 0;
            asked = -1;
            scannedAt = 0;
            broken = !ddc.redetect();
            return;
        }
        broken = false;
        store.take(controls, all);
        const steps = early, level = asked;
        early = 0;
        asked = -1;
        if (level >= 0 || steps !== 0)
            set(level >= 0 ? level : Math.round((value + 5 * steps) / 5) * 5);
    }

    function writeDone(sent, ok, controls, code) {
        const newer = wire.queued(sent.id);
        if (ok) {
            broken = false;
            store.take(controls, false);
        } else if (sent.id === "brightness") {
            early = 0;
            asked = -1;
            // Once more after the detect; a second failure finds the
            // detect spent and breaks.
            broken = !ddc.redetect();
            if (!broken) {
                if (!newer)
                    wire.put(sent.id, sent.value);
                return;
            }
        } else if (code === "notFound") {
            ddc.redetect();
        }
        if (newer)
            return;
        store.forget(sent.id);
        store.failed = !ok;
    }

    onBusChanged: {
        broken = false;
        scannedAt = 0;
    }

    readonly property ControlValues store: ControlValues {}

    // A detect waiting for the buses starts once the request is answered.
    readonly property MonitorWire wire: MonitorWire {
        bus: mon.bus
        paused: mon.ddc.paused
        onAnswered: (sent, ok, controls, code) => sent.id === undefined ? mon.readDone(sent.all, ok, controls) : mon.writeDone(sent, ok, controls, code)
        onBusyChanged: if (!busy)
            mon.ddc.tryDetect()
    }
}
