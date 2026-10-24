pragma Singleton

// Tailscale through isla-system's LocalAPI client: whether tailscaled runs here, its state, peers and exit node while a view watches, and turning it on or off or picking the exit node.
import QtQuick
import Quickshell
import qs.services.core

// Views hold the watch through a TailscaleWatch while they are on screen;
// the first hold sends `tailscaleWatch` (the helper then follows tailscaled's
// IPN bus, event driven, nothing polls) and `tailscaleUnwatch` goes 1 s after
// the last release, so a card closing into the pill row never reconnects
// (packages/isla-system/PROTOCOL.md, "Tailscale"). `present` comes from a
// stat of tailscaled's socket at start and on resume, so the glance costs
// nothing while nothing shows it.
Singleton {
    id: root

    // tailscaled's socket exists: the glance is available.
    property bool present: false
    // "unknown" before the first event of a watch, then the helper's:
    // running, stopped, starting, needsLogin, needsMachineAuth, otherUser,
    // unavailable.
    property string state: "unknown"
    readonly property bool on: state === "running"
    property string tailnet: ""
    // This device: { name, ip }, or null.
    property var device: null
    // [{ id, name, os, ip, online, exitNode, exitNodeOption }], online first.
    property var peers: []
    // { id, name } or null.
    property var exitNode: null
    readonly property int online: peers.filter(p => p.online).length
    readonly property var exitNodes: peers.filter(p => p.exitNodeOption)
    // tailscaled lets this user change it (root or its operator), as the
    // prefs say; a refused change sets it false too.
    property bool operator: true
    // What a change is doing ("running", "exitNode") until it answers.
    property string busy: ""
    // The last change's failure, in words ("" for none); "denied" changes
    // show the operator hint instead.
    property string error: ""
    property bool denied: false

    // owner -> true; whether `tailscaleWatch` was sent.
    property var holders: ({})
    property bool watching: false
    property int nextOwner: 1

    function owner() {
        return "t" + nextOwner++;
    }

    function hold(id) {
        holders = Object.assign({}, holders, {
            [id]: true
        });
        linger.stop();
        watch();
    }

    // Sends the watch once something holds it and tailscaled is there.
    function watch() {
        if (watching || !present || Object.keys(holders).length === 0)
            return;
        watching = true;
        IslaSystem.request("tailscaleWatch", {}, (ok, code) => {
            if (!ok)
                root.lost();
        });
    }

    function release(id) {
        if (!(id in holders))
            return;
        const next = Object.assign({}, holders);
        delete next[id];
        holders = next;
        if (Object.keys(next).length === 0 && watching)
            linger.restart();
    }

    function unwatch() {
        if (Object.keys(holders).length > 0 || !watching)
            return;
        watching = false;
        IslaSystem.request("tailscaleUnwatch", {}, null);
    }

    function probe() {
        IslaSystem.request("tailscaleProbe", {}, (ok, result) => {
            if (!ok) {
                if (result === "unknown")
                    console.warn("isla-system has no Tailscale client");
                root.present = false;
                return;
            }
            root.present = result.present === true;
            root.watch();
        });
    }

    // The socket is gone (the watch answered offline): the glance hides
    // until a probe finds it again. A tailscaled restart under a watch is
    // only `unavailable` for a moment: the helper reconnects by itself.
    function lost() {
        watching = false;
        present = false;
        state = "unknown";
    }

    function take(m) {
        state = m.state;
        if (m.state === "unavailable")
            return;
        tailnet = m.tailnet ?? "";
        device = m.self ?? null;
        peers = m.peers ?? [];
        exitNode = m.exitNode ?? null;
        operator = m.operator !== false;
        if (operator)
            denied = false;
    }

    function setRunning(running) {
        change("running", {
            running: running
        });
    }

    // "" turns the exit node off.
    function setExitNode(id) {
        change("exitNode", {
            exitNode: id
        });
    }

    function change(what, args) {
        if (busy !== "")
            return;
        busy = what;
        error = "";
        IslaSystem.request("tailscaleSet", args, (ok, code, message) => {
            root.busy = "";
            if (ok)
                return;
            if (code === "denied") {
                root.denied = true;
                root.operator = false;
            } else {
                root.error = code === "offline" ? "Tailscale is not running." : message !== "" ? "Tailscale refused: " + message : "Tailscale did not answer. Try again.";
            }
        });
    }

    Component.onCompleted: probe()

    Timer {
        id: linger

        interval: 1000
        onTriggered: root.unwatch()
    }

    Connections {
        target: IslaSystem

        function onEvent(m) {
            if (m.event === "tailscale")
                root.take(m);
        }

        function onResumed() {
            root.probe();
        }

        // A restarted helper watches nothing: probe and watch again.
        function onStopped() {
            root.watching = false;
            root.state = "unknown";
            Qt.callLater(root.probe);
        }
    }
}
