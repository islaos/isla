pragma Singleton

// The System glance's numbers: isla-system's sampler, watched only while a view on screen shows them, its latest sample and the graphs' history.
import QtQuick
import Quickshell
import qs.services.core
import "history.js" as History
import "samples.js" as Samples

// Views hold the sampler through a SamplerWatch while they are on screen;
// this sends isla-system the union of their kinds at the shortest interval
// (`watch`), and `unwatch` 1 s after the last one lets go, so a view
// handing over to another (the card closing into the pill row, Back to
// panel) never restarts the helper's baselines (packages/isla-system/
// PROTOCOL.md, "System sampler"). Each kind's latest values are null until
// its first sample; a kind watched again after 5 s without samples starts
// empty, never from stale numbers. No Isla.Graph here: the history is
// plain lists, which only the views that draw graphs hand to one.
Singleton {
    id: root

    // False once the helper refused `watch` (an isla-system without the
    // sampler): the System glance hides.
    property bool supported: true
    readonly property bool available: supported && !IslaSystem.failed
    // NVML answered (the reply to `watch`): the card shows its GPU tile.
    // True until the first reply says otherwise, the desktop's case.
    property bool gpu: true
    property string gpuName: ""
    // The dev fake (isladevsystem) feeds take() itself: the helper's word is ignored.
    property bool fake: false

    // The latest sample per kind (PROTOCOL.md's fields), null before it.
    property var cpu: null
    property var memory: null
    property var disks: null
    property var network: null
    property var gpuNow: null
    property var sensors: null
    property var load: null
    property var processes: null

    // The graphs' history ({ values, peak }, history.js): CPU and GPU busy
    // %, memory used %, network bytes per second down and up.
    property var cpuHistory: History.empty()
    property var gpuHistory: History.empty()
    property var memoryHistory: History.empty()
    property var rxHistory: History.empty()
    property var txHistory: History.empty()

    // owner -> { kinds, interval }; the watch last sent ("" for none).
    property var holders: ({})
    property var watched: []
    property string sent: ""
    property int nextOwner: 1
    // kind -> when its last sample came (ms).
    property var seen: ({})

    function owner() {
        return "w" + nextOwner++;
    }

    function hold(id, kinds, interval) {
        holders = Object.assign({}, holders, {
            [id]: {
                kinds: kinds,
                interval: interval
            }
        });
        linger.stop();
        Qt.callLater(sync);
    }

    function release(id) {
        if (!(id in holders))
            return;
        const next = Object.assign({}, holders);
        delete next[id];
        holders = next;
        Qt.callLater(sync);
    }

    // One `watch` for every hold change in the same turn; with no holds
    // left, the linger before `unwatch`.
    function sync() {
        const list = Object.values(holders);
        if (list.length === 0) {
            if (sent !== "")
                linger.restart();
            return;
        }
        const plan = Samples.union(list);
        const kinds = plan.kinds, interval = plan.interval;
        const key = kinds.join(",") + "@" + interval;
        if (key === sent)
            return;
        for (const kind of kinds)
            if (!watched.includes(kind) && Date.now() - (seen[kind] ?? 0) > 5000)
                forget(kind);
        sent = key;
        watched = kinds;
        IslaSystem.request("watch", {
            kinds: kinds,
            interval: interval
        }, (ok, result) => {
            // NVML loads with the first watch that asks for the GPU; a
            // reply before that says nothing about it.
            if (ok && kinds.includes("gpu") && !root.fake) {
                root.gpu = result.gpu === true;
                root.gpuName = result.gpuName ?? "";
            } else if (!ok && result === "unknown") {
                console.warn("isla-system has no sampler"); // i18n: not text
                root.supported = false;
            }
        });
    }

    function unwatch() {
        if (Object.keys(holders).length > 0 || sent === "")
            return;
        IslaSystem.request("unwatch", {}, null);
        sent = "";
        watched = [];
    }

    function forget(kind) {
        Samples.forget(root, kind);
    }

    function take(m) {
        const now = Date.now();
        const next = Object.assign({}, seen);
        for (const kind of watched)
            if (m[kind] !== undefined)
                next[kind] = now;
        seen = next;
        Samples.apply(root, m);
    }

    // One run per last release, so idle still costs nothing.
    Timer {
        id: linger

        interval: 1000
        onTriggered: root.unwatch()
    }

    Connections {
        target: IslaSystem

        function onEvent(m) {
            if (m.event === "sample" && !root.fake)
                root.take(m);
        }

        // A restarted helper samples nothing: the watch goes again once it
        // is back (CoreProcess queues it until then).
        function onStopped() {
            if (root.sent === "")
                return;
            root.sent = "";
            Qt.callLater(root.sync);
        }
    }
}
