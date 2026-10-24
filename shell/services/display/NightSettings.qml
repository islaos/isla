// Night light's saved choices (night.json in Isla's state folder): the schedule, warmth, custom times, and the on or off forced over the schedule.
import QtQuick
import Quickshell.Io

// Read and changed through NightLight only. `schedule` is "manual", "sun"
// (sunset to sunrise) or "custom" (`from` to `to`, "HH:mm"); `warmth` in
// kelvin, 3200 to 6500. Manual keeps `manualOn`; a schedule may be forced
// on or off (`forced`, "on", "off" or "") until `forcedUntil` (ms since
// the epoch), its next change. Plain properties written as one JSON
// document shortly after a change (save(), so a warmth drag writes once):
// a JsonAdapter writes and reloads on every property set, which undid the
// second of two set together.
FileView {
    id: file

    required property string dir

    property string schedule: "manual"
    property int warmth: 3800
    property string from: "21:00"
    property string to: "07:00"
    property bool manualOn: false
    property string forced: ""
    property real forcedUntil: 0

    readonly property var keys: ["schedule", "warmth", "from", "to", "manualOn", "forced", "forcedUntil"]

    signal ready

    function save() {
        later.restart();
    }

    function write() {
        const out = {};
        keys.forEach(k => out[k] = file[k]);
        mkdir.running = true;
        setText(JSON.stringify(out, null, 2) + "\n");
    }

    path: dir + "/night.json"
    printErrors: false
    atomicWrites: true
    onLoaded: {
        try {
            const saved = JSON.parse(text());
            keys.forEach(k => {
                if (k in saved && typeof saved[k] === typeof file[k])
                    file[k] = saved[k];
            });
        } catch (e) {}
        ready();
    }
    onLoadFailed: ready()

    readonly property Timer later: Timer {
        interval: 300
        onTriggered: file.write()
    }

    readonly property Process mkdir: Process {
        command: ["mkdir", "-p", file.dir]
    }
}
