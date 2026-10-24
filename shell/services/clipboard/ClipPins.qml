// The clipboard's pinned items: their records in `dir`/clipboard.json, their bytes in `dir`/clipboard/, apart from cliphist so Clear history and its cap never drop them.
import QtQuick
import Quickshell.Io

// A pin is { key, kind, title, ext, preview, at, pinnedAt }, newest pin
// first; its bytes are the file `blobs`/key (Clipboard writes it before
// adding the record, and removes it with the record).
FileView {
    id: file

    required property string dir
    readonly property string blobs: dir + "/clipboard"
    readonly property var list: store.pins

    function add(pin) {
        store.pins = [pin].concat(store.pins.filter(p => p.key !== pin.key));
    }

    function remove(key) {
        store.pins = store.pins.filter(p => p.key !== key);
    }

    function clear() {
        store.pins = [];
    }

    function blob(key) {
        return blobs + "/" + key;
    }

    path: dir + "/clipboard.json"
    printErrors: false
    // A first run has no file: the first pin writes it (blobs makes the
    // directory before).
    onAdapterUpdated: writeAdapter()
    adapter: store

    // Typed var: qmllint cannot see JsonAdapter's own properties.
    readonly property var store: JsonAdapter {
        property var pins: []
    }
}
