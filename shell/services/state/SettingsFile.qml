// Keeps an adapter in `dir`/state.json: writes it on every change, and the defaults on a first run.

import Quickshell.Io

FileView {
    id: file

    // Directory holding state.json, created on a first run.
    required property string dir

    readonly property Process mkdir: Process {
        command: ["mkdir", "-p", file.dir]
        onExited: file.writeAdapter()
    }

    path: dir + "/state.json"
    printErrors: false
    // A first run has no file yet: write the defaults so the next
    // toggle has something to update.
    onLoadFailed: error => {
        if (error === FileViewError.FileNotFound)
            file.mkdir.running = true;
    }
    onAdapterUpdated: file.writeAdapter()
}
