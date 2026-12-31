// The Tailscale glance's words: its state line in the pill and the bubble, the card's lines, and a peer's line.
.pragma library

// `t` is the Tailscale singleton (qs.services.tailscale).

function peers(n) {
    return qsTrId("glances.words.nPeerS", n);
}

// A state that is not running, in words; "" while it is.
function stateWord(t) {
    switch (t.state) {
        case "running":
            return "";
        case "stopped":
            return qsTrId("glances.words.offTailscale");
        case "needsLogin":
            return qsTrId("glances.words.needsLogin");
        case "needsMachineAuth":
            return qsTrId("glances.words.needsApproval");
        case "otherUser":
            return qsTrId("glances.words.inUseByAnotherUser");
        case "unavailable":
            return qsTrId("glances.words.notRunning");
        case "unknown":
            return "";
        default:
            return qsTrId("glances.words.starting");
    }
}

// The pill row: "exit node off, 4 peers", "via homelab, 4 peers", or the state.
function short(t) {
    if (!t.on) return stateWord(t);
    return t.exitNode
        ? qsTrId("glances.words.viaNPeerS", t.online).arg(t.exitNode.name)
        : qsTrId("glances.words.exitNodeOffNPeer", t.online);
}

// The bubble: "4 peers", "via homelab", or the state.
function mini(t) {
    if (!t.on) return stateWord(t) || "Tailscale"; // i18n: not text
    return t.exitNode ? qsTrId("glances.words.via").arg(t.exitNode.name) : peers(t.online);
}

// The card head's line: the tailnet while on, else the state.
function sub(t) {
    if (t.on) return t.tailnet !== "" ? t.tailnet : qsTrId("glances.words.connected");
    return stateWord(t) || "\u00a0";
}

// The power row's line.
function powerLine(t) {
    if (t.busy === "running") return t.on ? qsTrId("glances.words.turningOff") : qsTrId("glances.words.turningOn");
    if (t.on && t.device) return t.device.ip !== "" ? t.device.name + ", " + t.device.ip : t.device.name;
    return stateWord(t) || "\u00a0";
}

// What to do when it cannot be turned on from here; "" when it can.
function blocked(t) {
    switch (t.state) {
        case "needsLogin":
            return qsTrId("glances.words.logInWithTailscaleLogin");
        case "needsMachineAuth":
            return qsTrId("glances.words.anAdminOfTheTailnet");
        case "otherUser":
            return qsTrId("glances.words.anotherUserOfThisComputer");
        case "unavailable":
            return qsTrId("glances.words.tailscaledIsNotRunning");
        default:
            return "";
    }
}

// A peer's line: "linux, 100.64.0.2", or "Offline".
function peerLine(p) {
    if (!p.online) return qsTrId("glances.words.offline");
    return p.ip !== "" ? (p.os !== "" ? p.os + ", " + p.ip : p.ip) : p.os;
}

function operatorHint() {
    return qsTrId("glances.words.needsOperatorRun").arg("sudo tailscale set --operator=$USER"); // i18n: not text
}
