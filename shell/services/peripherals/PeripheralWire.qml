// One device's writes to isla-system: debounced, queued by control, one in flight, the last value wins.
import QtQuick
import qs.services.core

QtObject {
    id: wire

    required property string deviceId
    property bool busy: false
    // Control id -> the value still to send.
    property var queue: ({})

    signal answered(string id, bool ok, var controls)

    function queued(id) {
        return queue[id] !== undefined;
    }

    function put(id, value) {
        const next = Object.assign({}, queue);
        next[id] = value;
        queue = next;
        debounce.restart();
    }

    function pump() {
        const id = Object.keys(queue)[0];
        if (busy || debounce.running || id === undefined)
            return;
        const value = queue[id];
        const next = Object.assign({}, queue);
        delete next[id];
        queue = next;
        busy = true;
        IslaSystem.request("peripheralSet", {
            device: deviceId,
            control: id,
            value: value
        }, (ok, result) => {
            // The device may be gone by now.
            if (!wire)
                return;
            wire.busy = false;
            wire.answered(id, ok, ok ? result.controls : []);
            wire.pump();
        });
    }

    readonly property Timer debounce: Timer {
        interval: 120
        onTriggered: wire.pump()
    }
}
