// Tailscale's state and its changes: the properties views read (state, peers, exit node) and the requests that turn it on or off or pick the exit node.

import QtQuick
import Quickshell
import qs.services.core

// The first link of Tailscale's chain: what a watch last reported
// (`take`) and the changes sent to isla-system (`change`). Tailscale adds
// the watching itself.
Singleton {
    id: root

    // tailscaled's socket exists: the glance is available.
    property bool present: false
    // "unknown" before the first event of a watch, then the helper's:
    // running, stopped, starting, needsLogin, needsMachineAuth, otherUser,
    // unavailable.
    property string state: "unknown" // i18n: not text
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
    property var trouble: null
    readonly property string error: trouble?.() ?? ""
    property bool denied: false

    function take(m) {
        state = m.state;
        if (m.state === "unavailable")
            return;
        tailnet = orElse(m.tailnet, "");
        device = orElse(m.self, null);
        peers = orElse(m.peers, []);
        exitNode = orElse(m.exitNode, null);
        takeOperator(m.operator !== false);
    }

    function orElse(value, fallback) {
        return value ?? fallback;
    }

    function takeOperator(allowed) {
        operator = allowed;
        if (allowed)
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
        trouble = null;
        IslaSystem.request("tailscaleSet", args, (ok, code, message) => {
            root.busy = "";
            if (ok)
                return;
            if (code === "denied") {
                root.denied = true;
                root.operator = false;
            } else {
                root.trouble = code === "offline" ? () => qsTrId("tailscale.tailscaleState.tailscaleIsNotRunning") : message !== "" ? () => qsTrId("tailscale.tailscaleState.tailscaleRefused").arg(message) : () => qsTrId("tailscale.tailscaleState.tailscaleDidNotAnswerTry");
            }
        });
    }
}
