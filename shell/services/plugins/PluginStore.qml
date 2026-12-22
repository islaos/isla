pragma Singleton

// The plugins on disk and their switches, through isla-plugin: watches plugins.json, scans when something is enabled or the page is open, and runs the page's changes.
import QtQuick
import Quickshell
import Quickshell.Io

// Nothing runs while no plugin is enabled and the Plugins page is closed:
// only the watch on plugins.json, which isla-plugin alone writes.
Singleton {
    id: root

    readonly property string binary: Quickshell.env("ISLA_PLUGIN_BIN") || "isla-plugin"
    readonly property string dir: (Quickshell.env("XDG_STATE_HOME") || Quickshell.env("HOME") + "/.local/state") + "/isla"
    // `isla-plugin list --json`, or [] while it is not needed.
    property var entries: []
    // The Plugins page is on screen.
    property bool watching: false
    property bool enabledAny: false
    property var queue: []

    function scan() {
        if (!enabledAny && !watching) {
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
        let state = {};
        try {
            state = JSON.parse(text);
        } catch (error) {}
        enabledAny = (state.enabled?.length ?? 0) > 0;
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

        command: ["sh", "-c", "mkdir -p \"$1\" && { [ -e \"$1/plugins.json\" ] || echo '{}' > \"$1/plugins.json\"; }", "sh", root.dir]
        onExited: code => {
            if (code === 0)
                file.reload();
        }
    }

    Process {
        id: lister

        property bool again: false

        command: [root.binary, "list", "--json"]
        stdout: StdioCollector {
            onStreamFinished: {
                try {
                    root.entries = JSON.parse(text);
                } catch (error) {
                    console.warn("isla-plugin list:", error);
                }
            }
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
