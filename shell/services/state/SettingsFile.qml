// Keeps an adapter in `dir`/state.json: writes it on every change, the defaults on a first run, and says when the saved values are in.

import Quickshell.Io

FileView {
    id: file

    // Directory holding state.json, created on a first run.
    required property string dir
    // The file was read (or found missing): the adapter holds what was
    // saved, not just its defaults. It loads after the shell starts.
    property bool settled: false

    readonly property Process mkdir: Process {
        command: ["mkdir", "-p", file.dir]
        onExited: file.writeAdapter()
    }

    path: dir + "/state.json"
    printErrors: false
    // A first run has no file yet: write the defaults so the next
    // toggle has something to update.
    onLoaded: settled = true
    onLoadFailed: error => {
        settled = true;
        if (error === FileViewError.FileNotFound)
            file.mkdir.running = true;
    }
    onAdapterUpdated: file.writeAdapter()
}
