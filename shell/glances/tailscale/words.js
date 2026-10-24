// The Tailscale glance's words: its state line in the pill and the bubble, the card's lines, and a peer's line.
.pragma library

// `t` is the Tailscale singleton (qs.services.tailscale).

function peers(n) {
    return n === 1 ? "1 peer" : n + " peers";
}

// A state that is not running, in words; "" while it is.
function stateWord(t) {
    switch (t.state) {
    case "running":
        return "";
    case "stopped":
        return "Off";
    case "needsLogin":
        return "Needs login";
    case "needsMachineAuth":
        return "Needs approval";
    case "otherUser":
        return "In use by another user";
    case "unavailable":
        return "Not running";
    case "unknown":
        return "";
    default:
        return "Starting";
    }
}

// The pill row: "exit node off, 4 peers", "via homelab, 4 peers", or the state.
function short(t) {
    if (!t.on)
        return stateWord(t);
    return (t.exitNode ? "via " + t.exitNode.name : "exit node off") + ", " + peers(t.online);
}

// The bubble: "4 peers", "via homelab", or the state.
function mini(t) {
    if (!t.on)
        return stateWord(t) || "Tailscale";
    return t.exitNode ? "via " + t.exitNode.name : peers(t.online);
}

// The card head's line: the tailnet while on, else the state.
function sub(t) {
    if (t.on)
        return t.tailnet !== "" ? t.tailnet : "Connected";
    return stateWord(t) || "\u00a0";
}

// The power row's line.
function powerLine(t) {
    if (t.busy === "running")
        return t.on ? "Turning off" : "Turning on";
    if (t.on && t.device)
        return t.device.ip !== "" ? t.device.name + ", " + t.device.ip : t.device.name;
    return stateWord(t) || "\u00a0";
}

// What to do when it cannot be turned on from here; "" when it can.
function blocked(t) {
    switch (t.state) {
    case "needsLogin":
        return "Log in with tailscale login in a terminal.";
    case "needsMachineAuth":
        return "An admin of the tailnet has to approve this device.";
    case "otherUser":
        return "Another user of this computer runs Tailscale.";
    case "unavailable":
        return "tailscaled is not running.";
    default:
        return "";
    }
}

// A peer's line: "linux, 100.64.0.2", or "Offline".
function peerLine(p) {
    if (!p.online)
        return "Offline";
    return p.ip !== "" ? (p.os !== "" ? p.os + ", " + p.ip : p.ip) : p.os;
}

const operatorHint = "Needs operator: run sudo tailscale set --operator=$USER";
