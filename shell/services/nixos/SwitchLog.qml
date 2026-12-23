pragma Singleton

// The NixOS switch's log for the card: switch.log's last 500 lines made safe to show, read again on each change only while the island's switch runs, waits to be dismissed, or a card shows the log.
import QtQuick
import Quickshell
import Quickshell.Io
import "log.js" as Log

// switch.sh truncates $XDG_RUNTIME_DIR/isla/switch.log at each start and
// the command appends to it. The FileView watches it (inotify, nothing at
// rest) and reads it again at most 4 times a second, 250 ms after a
// change; with nothing to show it holds no path at all. The text is plain
// (log.js cleans it), for a PlainText view.
Singleton {
    id: root

    readonly property string file: (Quickshell.env("XDG_RUNTIME_DIR") ?? "") + "/isla/switch.log" // i18n: not text
    // Views that show the log (the card's panel).
    property int watchers: 0
    // The user's choice in the card: the log panel open. Kept for the
    // session.
    property bool shown: false
    readonly property bool active: SwitchRun.available && (SwitchRun.active || watchers > 0 || (NixSwitch.ownRun && NixSwitch.needsDismiss))
    property string text: ""
    // Older lines were dropped.
    property bool cut: false
    // What the finished card names: the units that failed to start, and
    // the first error when nix gave none. They outlive `text`, which goes
    // with `active`.
    property var failedUnits: []
    // The log was read at least once since it became active, and whether
    // it says the activation began (update-sys's "activating as root").
    property bool ready: false
    property bool activated: false
    property string firstError: ""

    function hold(on) {
        watchers = Math.max(0, watchers + (on ? 1 : -1));
    }

    function copy() {
        Quickshell.clipboardText = text;
    }

    function take(raw) {
        const t = Log.tail(raw);
        text = t.text;
        cut = t.cut;
        failedUnits = Log.failedUnits(t.text);
        activated = /^\s*activating\b/im.test(t.text);
        ready = true;
        firstError = t.text !== "" ? Log.firstError(t.text) : "";
    }

    onActiveChanged: {
        if (active)
            return;
        settle.stop();
        text = "";
        cut = false;
        ready = false;
    }

    Connections {
        target: SwitchRun

        function onBegun(resumed) {
            if (resumed)
                return;
            root.text = "";
            root.activated = false;
            root.ready = false;
            root.failedUnits = [];
            root.firstError = "";
        }
    }

    Timer {
        id: settle

        interval: 250
        onTriggered: view.reload()
    }

    FileView {
        id: view

        path: root.active ? root.file : ""
        watchChanges: true
        printErrors: false
        onFileChanged: {
            if (!settle.running)
                settle.start();
        }
        onLoaded: root.take(text())
    }
}
