pragma Singleton

// Lock and idle settings (idle.json in Isla's state folder): Lock after and Turn off monitors after, in seconds (0: never), which isla-idle renders into hypridle's config.
import QtQuick
import Quickshell
import Quickshell.Io

// The file is the Settings app's (slice 15) to write; isla-idle
// (modules/lock/isla-idle.sh) reads it as hypridle starts, and a systemd path
// unit restarts hypridle when it changes. Here it is only read, for the
// Keep awake line on the Power page, and followed through inotify. A key
// that is missing or not a whole number of seconds from 0 to 86400 keeps
// its default, as isla-idle reads it.
Singleton {
    id: root

    readonly property int defaultLockAfter: 600
    readonly property int defaultMonitorsOffAfter: 300
    readonly property string path: (Quickshell.env("XDG_STATE_HOME") || (Quickshell.env("HOME") + "/.local/state")) + "/isla/idle.json"

    property int lockAfter: defaultLockAfter
    property int monitorsOffAfter: defaultMonitorsOffAfter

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
    }

    FileView {
        path: root.path
        watchChanges: true
        printErrors: false
        onFileChanged: reload()
        onLoaded: root.read(text())
        onLoadFailed: root.read("{}")
    }
}
