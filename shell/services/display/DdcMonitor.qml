// One monitor's brightness over DDC/CI: its bus from Ddc's detect, the level it reads, and the writes, debounced with one in flight and the last value winning.
import QtQuick
import qs.services.vpn
import "ddc.js" as Parse

// ANALYSIS "Brightness (DDC/CI)": DDC writes wear some monitors' EEPROM
// and two ddcutil runs on one bus at once corrupt each other. `value` is
// the target (0 to 100 percent of the monitor's own maximum) the moment it
// is set, so a slider shows it while the write waits: 300 ms after the
// last change one `setvcp` goes out; a change while it runs waits for it
// and only the latest goes next. A read never overtakes a write. Nothing
// runs while Ddc detects (`ddc.paused`, detect probes every bus): the
// queue resumes after it. `known` says a level was read or set: 0% is a
// real level on many monitors, so an unread one is never taken for 0.
// A failed command asks Ddc to detect again (a cached bus may have moved)
// once per set of screens; past that the monitor is `broken` (its slider
// disabled) until a detect finds it answering or a user action's command
// succeeds.
QtObject {
    id: mon

    required property string name
    required property var ddc

    readonly property var display: ddc.displays[name] ?? null
    readonly property int bus: display ? display.bus : -1
    // The detect found it answering DDC/CI.
    readonly property bool answers: display !== null && display.ok
    // It answers and is not failing since (`broken`).
    readonly property bool available: answers && !broken
    // The level was read (or set) at least once; `value` means nothing
    // before.
    property bool known: false
    property int value: 0
    // The raw value of 100% (VCP 0x10's maximum, from the first read).
    property int max: 100
    property bool broken: false

    // Private: a write is due after the running command, a read is due,
    // and steps taken before the level was known (applied once read).
    property bool dirty: false
    property bool readDue: false
    property int early: 0
    // A level asked for before the first read (-1: none), set once read.
    property int asked: -1
    // When the level was last read (ms since the epoch).
    property real readAt: 0

    // Before the first read the level waits for it (a slider is disabled
    // then; IPC `set` may come first).
    function set(pct) {
        if (!usable())
            return;
        if (!known) {
            asked = Math.max(0, Math.min(100, Math.round(pct)));
            read();
            return;
        }
        value = Math.max(0, Math.min(100, Math.round(pct)));
        readDue = false;
        dirty = true;
        debounce.restart();
    }

    // 5% up or down from the level; before the first read, from the level
    // that read finds (and nowhere if it finds none).
    function step(dir) {
        if (!usable())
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
        if (!usable() || dirty || (early === 0 && asked < 0 && Date.now() - readAt < 60000))
            return;
        if (proc.running || ddc.paused) {
            readDue = true;
            return;
        }
        readAt = Date.now();
        run(["getvcp", "10", "--brief"]);
    }

    // A broken monitor still takes a user action (a key, IPC, a view
    // opening reads it): one attempt per action, debounced like any other,
    // and nothing retries on its own, so a failing bus never loops.
    function usable() {
        return answers;
    }

    function run(args) {
        proc.start(["--bus", String(bus)].concat(args));
    }

    function flush() {
        if (proc.running || ddc.paused || !dirty)
            return;
        dirty = false;
        run(["setvcp", "10", String(Math.round(value * max / 100)), "--noverify"]);
    }

    // After Ddc's detect: what waited goes out.
    function resume() {
        if (dirty && !debounce.running)
            flush();
        else if (readDue && !dirty) {
            readDue = false;
            read();
        }
    }

    function readDone(out) {
        const v = Parse.vcp(out);
        if (v) {
            max = v.max;
            value = Math.round(v.value * 100 / v.max);
            known = true;
        }
        const steps = early, wanted = asked;
        early = 0;
        asked = -1;
        if (known && wanted >= 0)
            set(wanted);
        else if (known && steps !== 0)
            set(Math.round((value + 5 * steps) / 5) * 5);
    }

    function finished(out, code) {
        const reading = proc.command.indexOf("getvcp") >= 0;
        if (code !== 0) {
            early = 0;
            asked = -1;
            broken = !ddc.redetect();
            // A write that failed goes again after the detect (once: a
            // second failure finds the detect spent and breaks). A broken
            // monitor's level is unknown again: the next action reads it
            // first, and the slider never shows a level that did not land.
            if (!reading && !broken)
                dirty = true;
            if (broken)
                known = false;
        } else {
            broken = false;
            if (reading && !dirty)
                readDone(out);
        }
        if (!ddc.paused)
            resume();
    }

    onBusChanged: broken = false

    // A detect waiting for the buses starts once this command has really
    // ended (`running` reads false only after `done`).
    readonly property CliProcess proc: CliProcess {
        cli: mon.ddc.cli
        onDone: (out, code) => mon.finished(out, code)
        onRunningChanged: if (!running)
            mon.ddc.tryDetect()
    }

    readonly property Timer debounce: Timer {
        interval: 300
        onTriggered: mon.flush()
    }
}
