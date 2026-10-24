// Holds the scratchpad's file open while it exists and `active`: Notes reads and watches the file only while one does.
import QtQuick
import qs.services.notes

QtObject {
    id: hold

    property bool active: true
    property bool held: false

    function sync() {
        if (active && !held) {
            held = true;
            Notes.watch();
        } else if (!active && held) {
            held = false;
            Notes.unwatch();
        }
    }

    onActiveChanged: sync()
    Component.onCompleted: sync()
    Component.onDestruction: {
        if (held)
            Notes.unwatch();
    }
}
