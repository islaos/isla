// Keeps an adapter in `dir`/state.json: writes it on every change, the defaults on a first run, and says when the saved values are in.

import Quickshell.Io

FileView {
    id: file

    // Directory holding state.json, created on a first run.
    required property string dir
    // The file was read (or found missing): the adapter holds what was
    // saved, not just its defaults. It loads after the shell starts.
    property bool settled: false
    // Rewrites values older versions saved: called with the file as saved
    // (parsed), it returns the new object or null. Applied before
    // `settled`, after the load handler returns, as one synchronous write
    // the adapter then reads whole: changes made through the adapter one
    // by one would each reload the previous write over the next.
    property var migrate: null
    // While true, a change to the adapter does not write the file: the
    // one changing several keys writes them once after (`batch`).
    property bool batching: false
    // Keys the Nix configuration sets ({key: value}): the adapter always
    // holds these, the file keeps what the user had.
    property var locked: ({})
    readonly property NixLayer layer: NixLayer {
        file: file
    }

    readonly property Process mkdir: Process {
        command: ["mkdir", "-p", file.dir]
        onExited: file.save()
    }

    path: dir + "/state.json"
    printErrors: false
    // A first run has no file yet: write the defaults so the next
    // toggle has something to update.
    onLoaded: {
        let raw = null;
        try {
            raw = JSON.parse(text());
        } catch (e) {}
        Qt.callLater(() => {
            const next = raw && typeof raw === "object" && file.migrate ? file.migrate(raw) : null;
            if (next) {
                file.blockWrites = true;
                file.setText(JSON.stringify(next, null, 2));
                file.blockWrites = false;
            }
            file.layer.apply(next ?? raw);
            file.settled = true;
        });
    }
    onLoadFailed: error => {
        layer.apply(null);
        settled = true;
        if (error === FileViewError.FileNotFound)
            file.mkdir.running = true;
    }
    onAdapterUpdated: if (!file.batching && !file.layer.applying) {
        file.layer.hold();
        file.save();
    }

    function save() {
        Object.keys(locked).length > 0 ? layer.write() : writeAdapter();
    }

    // Runs `change`, which sets several of the adapter's keys, then writes
    // them once, synchronously (`blockWrites`). Key by key, each change
    // started an asynchronous write, and a change landing while one was
    // under way was read back over: the keys flipped back and forth before
    // they settled. A batch nested in another (a key's change running a
    // handler that changes more) joins it; only the outermost writes.
    function batch(change) {
        const outer = batching;
        batching = true;
        change();
        batching = outer;
        if (outer)
            return;
        layer.hold();
        blockWrites = true;
        save();
        blockWrites = false;
    }
}
