// One monitor's requests to isla-system: writes debounced and queued by control, reads behind them, one in flight.
import QtQuick
import qs.services.core

// DDC writes wear some monitors' EEPROM, so a change waits 300 ms for the
// next one and only the last value of each control goes out. A read never
// overtakes a write. Nothing starts while Ddc is `paused` (a detect probes
// every bus); `pump` resumes. `answered(sent, ok, controls, code)` comes
// before `busy` goes false, so a detect it asks for starts after it.
QtObject {
    id: wire

    required property int bus
    required property bool paused
    property bool busy: false
    // Control id -> the value still to send.
    property var queue: ({})
    // The read still to send: "", "brightness" or "all".
    property string wanted: ""

    signal answered(var sent, bool ok, var controls, string code)

    function queued(id) {
        return queue[id] !== undefined;
    }

    function write(id, value) {
        put(id, value);
        debounce.restart();
    }

    // A value that goes again as soon as the wire is free.
    function put(id, value) {
        const next = Object.assign({}, queue);
        next[id] = value;
        queue = next;
    }

    function read(all) {
        if (all)
            wanted = "all";
        else if (wanted === "")
            wanted = "brightness";
        pump();
    }

    function pump() {
        if (busy || paused || bus < 0)
            return;
        const id = Object.keys(queue)[0];
        if (id !== undefined) {
            if (!debounce.running)
                sendWrite(id);
        } else if (wanted !== "") {
            sendRead();
        }
    }

    function sendWrite(id) {
        const value = queue[id];
        const next = Object.assign({}, queue);
        delete next[id];
        queue = next;
        send("monitorSet", {
            control: id,
            value: value
        }, {
            id: id,
            value: value
        });
    }

    function sendRead() {
        const all = wanted === "all";
        wanted = "";
        send("monitorRead", all ? {} : {
            control: "brightness"
        }, {
            all: all
        });
    }

    function send(cmd, args, sent) {
        busy = true;
        IslaSystem.request(cmd, Object.assign({
            bus: bus
        }, args), (ok, result) => {
            // The monitor may be gone by now.
            if (!wire)
                return;
            wire.answered(sent, ok, ok ? result.controls : [], ok ? "" : result);
            wire.busy = false;
            wire.pump();
        });
    }

    readonly property Timer debounce: Timer {
        interval: 300
        onTriggered: wire.pump()
    }
}
