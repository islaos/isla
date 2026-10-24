pragma Singleton

// Lock and idle settings (idle.json in Isla's state folder): Lock after and Turn off monitors after in seconds (0: never), Lock before sleep and Apps can keep the screen awake, which isla-idle renders into hypridle's config.
import QtQuick
import Quickshell
import Quickshell.Io

// The Settings app's Lock and idle writes the file (set(), 1 s after the
// last change); isla-idle
// (modules/lock/isla-idle.sh) reads it as hypridle starts, and a systemd
// path unit restarts hypridle when it changes. It is followed here
// through inotify, for that section, the Keep awake line on the Power
// page, Session's suspend (Lock before sleep) and Keep awake's own hold
// (Apps can keep the screen awake). A time that is missing or not a whole
// number of seconds from 0 to 86400 keeps its default; a switch is on
// unless it is exactly false, as isla-idle reads them.
Singleton {
    id: root

    readonly property int defaultLockAfter: 600
    readonly property int defaultMonitorsOffAfter: 300
    readonly property string path: (Quickshell.env("XDG_STATE_HOME") || (Quickshell.env("HOME") + "/.local/state")) + "/isla/idle.json"

    property int lockAfter: defaultLockAfter
    property int monitorsOffAfter: defaultMonitorsOffAfter
    property bool lockBeforeSleep: true
    property bool appsKeepAwake: true

    function seconds(value, fallback) {
        return Number.isInteger(value) && value >= 0 && value <= 86400 ? value : fallback;
    }

    function read(text) {
        let saved = {};
        try {
            saved = JSON.parse(text) ?? {};
        } catch (e) {
            console.warn("isla: idle.json does not parse, using the defaults");
        }
        lockAfter = seconds(saved.lockAfter, defaultLockAfter);
        monitorsOffAfter = seconds(saved.monitorsOffAfter, defaultMonitorsOffAfter);
        lockBeforeSleep = saved.lockBeforeSleep !== false;
        appsKeepAwake = saved.appsKeepAwake !== false;
    }

    // One key ("lockAfter", "monitorsOffAfter", "lockBeforeSleep",
    // "appsKeepAwake") to `value` at once; the file follows 1 s after the
    // last change, whole, so a burst of picks restarts hypridle once.
    function set(key, value) {
        if (root[key] === value)
            return;
        root[key] = value;
        writer.restart();
    }

    function write() {
        file.setText(JSON.stringify({
            lockAfter: lockAfter,
            monitorsOffAfter: monitorsOffAfter,
            lockBeforeSleep: lockBeforeSleep,
            appsKeepAwake: appsKeepAwake
        }, null, 2) + "\n");
    }

    // The island stopping with a change still waiting: written now, and
    // synchronously (FileView writes on a thread otherwise, which may not
    // finish before the island is gone).
    Component.onDestruction: if (writer.running) {
        writer.stop();
        file.blockWrites = true;
        write();
    }

    Timer {
        id: writer

        interval: 1000
        onTriggered: root.write()
    }

    FileView {
        id: file

        path: root.path
        watchChanges: true
        printErrors: false
        onFileChanged: reload()
        // A change still waiting to be written wins over the file.
        onLoaded: if (!writer.running)
            root.read(text())
        onLoadFailed: root.read("{}")
    }
}
