// A device's controls by id (a monitor, a mouse, a headset) as it last answered them, under the values asked for and not yet confirmed.
import QtQuick

// `shown` is what the views bind to: the asked value the moment it is set,
// the old one again once it is forgotten.
QtObject {
    id: store

    // Id -> the control as answered (PROTOCOL.md, "Monitors" and "Peripherals").
    property var reported: ({})
    // Id -> the value asked for.
    property var asked: ({})
    // A full read has answered.
    property bool scanned: false
    // The last write did not land.
    property bool failed: false
    readonly property var shown: {
        const out = {};
        for (const id in reported)
            out[id] = asked[id] === undefined ? reported[id] : over(reported[id], asked[id]);
        return out;
    }

    // An equalizer's bands are its `values`, every other kind has a `value`.
    function over(control, value) {
        const key = control.kind === "bands" ? "values" : "value";
        return Object.assign({}, control, {
            [key]: value
        });
    }

    function ask(id, value) {
        failed = false;
        const next = Object.assign({}, asked);
        next[id] = value;
        asked = next;
    }

    function forget(id) {
        const next = Object.assign({}, asked);
        delete next[id];
        asked = next;
    }

    // `all`: every control the device answers; else the ones to merge.
    function take(controls, all) {
        const next = all ? {} : Object.assign({}, reported);
        for (const control of controls)
            next[control.id] = control;
        reported = next;
        if (all)
            scanned = true;
    }
}
