pragma Singleton

// The plugins on disk and their switches, through isla-plugin: watches plugins.json, scans when something is enabled or the page is open, and runs the page's changes.
import QtQuick
import Quickshell
import Quickshell.Io
import "rules.js" as Rules

// Nothing runs while no plugin is enabled and the Plugins page is closed:
// only the watch on plugins.json, which isla-plugin alone writes.
Singleton {
    id: root

    readonly property string binary: Quickshell.env("ISLA_PLUGIN_BIN") || "isla-plugin" // i18n: not text
    readonly property string dir: (Quickshell.env("XDG_STATE_HOME") || Quickshell.env("HOME") + "/.local/state") + "/isla" // i18n: not text
    // `isla-plugin list --json`, or [] while it is not needed.
    property var entries: []
    // The Plugins page is on screen.
    property bool watching: false
    property var enabled: []
    property var queue: []
    // isla-plugin could not be started.
    property bool missing: false

    function scan() {
        if (enabled.length === 0 && !watching) {
            entries = [];
        } else if (lister.running) {
            lister.again = true;
        } else {
            lister.running = true;
        }
    }

    // One `isla-plugin` subcommand, after the ones before it.
    function change(args) {
        queue = queue.concat([args]);
        next();
    }

    function next() {
        if (changer.running || queue.length === 0)
            return;
        changer.command = [binary].concat(queue[0]);
        queue = queue.slice(1);
        changer.running = true;
    }

    function read(text) {
        enabled = Rules.enabledIds(text);
        // Off at once, not only when the next listing arrives.
        entries = Rules.gate(entries, enabled);
        scan();
    }

    onWatchingChanged: scan()

    FileView {
        id: file

        path: root.dir + "/plugins.json"
        watchChanges: true
        printErrors: false
        onFileChanged: reload()
        onLoaded: root.read(text())
        // A first run: the file must exist to be watched.
        onLoadFailed: error => {
            if (error === FileViewError.FileNotFound)
                create.running = true;
        }
    }

    Process {
        id: create

        command: ["sh", "-c", "mkdir -p \"$1\" && { [ -e \"$1/plugins.json\" ] || echo '{}' > \"$1/plugins.json\"; }", "sh", root.dir] // i18n: not text
        onExited: code => {
            if (code === 0)
                file.reload();
        }
    }

    Process {
        id: lister

        property bool again: false
        property bool started: false

        command: [root.binary, "list", "--json"]
        stdout: StdioCollector {
            onStreamFinished: {
                const found = Rules.listing(text);
                if (found.length === 0 && text.trim() !== "[]")
                    console.warn("isla-plugin list: no usable listing, plugins are off"); // i18n: not text
                root.entries = Rules.gate(found, root.enabled);
            }
        }
        onStarted: {
            started = true;
        }
        // A command that cannot start never exits, it only stops running.
        onRunningChanged: {
            if (running)
                started = false;
            else
                root.missing = !started;
        }
        onExited: {
            if (again) {
                again = false;
                Qt.callLater(root.scan);
            }
        }
    }

    Process {
        id: changer

        stderr: SplitParser {
            onRead: line => console.warn(line)
        }
        onExited: {
            file.reload();
            Qt.callLater(root.next);
        }
    }
}
