pragma ComponentBehavior: Bound

// Pritunl through its CLI: profiles, active connection state, connect with optional PIN/OTP and disconnect.
import QtQuick
import Quickshell
import Quickshell.Io
import qs.services.state
import "pritunl.js" as PritunlParse

// Status comes from `pritunl-client list -j`. A profile that uses PIN/OTP
// starts without a password first (using any cached token); if it drops
// back to off with AUTH_FAILED in its logs, `authProfile` and `authPrompt`
// open the inline password form in the VPN card.
Scope {
    id: root

    // ISLA_PRITUNL points the sandbox at a fake pritunl-client script.
    readonly property string cli: Quickshell.env("ISLA_PRITUNL") || "pritunl-client"

    property bool installed: false
    // "off", "connecting", "on" or "disconnecting".
    property string state: "off"
    readonly property bool on: state === "on"
    readonly property bool busy: state === "connecting" || state === "disconnecting"
    property var profiles: []
    property string activeId: ""
    property string profileName: ""
    property string shortName: ""
    property string server: ""
    property string ip: ""
    property string target: ""
    property real since: 0
    property string error: ""
    // Non-empty when the last connect needs a PIN/OTP/password.
    property string authProfile: ""
    property string authPrompt: ""
    readonly property string preferred: {
        const saved = IslaState.vpnPritunlProfile;
        if (saved && profiles.some(p => p.id === saved))
            return saved;
        return profiles.length ? profiles[0].id : "";
    }

    property bool pollAgain: false
    property int commands: 0
    property int pollFrom: 0
    property string pendingAuthCheck: ""

    function name(id) {
        const hit = profiles.find(p => p.id === id);
        return hit ? hit.name : "";
    }

    function connect(id, password) {
        const wanted = id || preferred;
        if (!wanted)
            return;
        IslaState.setIslandPref("vpnPritunlProfile", wanted);
        error = "";
        authProfile = "";
        authPrompt = "";
        pendingAuthCheck = wanted;
        state = "connecting";
        target = wanted;
        activeId = wanted;
        profileName = name(wanted);
        shortName = PritunlParse.shortName(profileName);
        commands++;
        const args = password ? ["start", wanted, "-p", password] : ["start", wanted];
        startProc.start(args);
    }

    function submitAuth(password) {
        if (!authProfile || !password)
            return;
        connect(authProfile, password);
    }

    function cancelAuth() {
        authProfile = "";
        authPrompt = "";
        error = "";
    }

    function disconnect() {
        const id = activeId || target || preferred;
        error = "";
        authProfile = "";
        authPrompt = "";
        pendingAuthCheck = "";
        if (!id) {
            state = "off";
            return;
        }
        state = "disconnecting";
        target = "";
        if (stopProc.running)
            return;
        commands++;
        stopProc.start(["stop", id]);
    }

    function toggle() {
        if (on || busy)
            disconnect();
        else
            connect(preferred, "");
    }

    function working() {
        return startProc.running || stopProc.running;
    }

    function refresh() {
        if (!installed)
            return;
        if (listProc.running) {
            pollAgain = true;
            return;
        }
        pollFrom = commands;
        listProc.start(["list", "-j"]);
    }

    function startDone(out, code) {
        commands++;
        if (code !== 0) {
            pendingAuthCheck = "";
            error = PritunlParse.errorLine(out) || "Pritunl failed to start";
        }
        refresh();
    }

    function stopDone(out, code) {
        commands++;
        if (code !== 0)
            error = PritunlParse.errorLine(out) || "Pritunl failed to stop";
        refresh();
    }

    function listDone(out, code) {
        if (code === 0 && pollFrom === commands && !working())
            applyList(PritunlParse.profiles(out));
        if (pollAgain) {
            pollAgain = false;
            refresh();
        }
    }

    function applyList(list) {
        profiles = list;
        const cur = PritunlParse.active(list);
        if (cur) {
            state = cur.state;
            activeId = cur.id;
            profileName = cur.name;
            shortName = cur.shortName;
            server = cur.server;
            ip = cur.ip;
            if (cur.state === "on") {
                target = "";
                pendingAuthCheck = "";
                authProfile = "";
                authPrompt = "";
                const start = Date.now() - cur.uptime * 1000;
                since = start && since && Math.abs(start - since) < 5000 ? since : start;
            } else {
                since = 0;
            }
            return;
        }
        const checkId = pendingAuthCheck;
        pendingAuthCheck = "";
        state = "off";
        activeId = "";
        profileName = "";
        shortName = "";
        server = "";
        ip = "";
        target = "";
        since = 0;
        if (checkId && !logsProc.running)
            logsProc.start(["logs", checkId]);
    }

    function logsDone(out) {
        const prompt = PritunlParse.authPrompt(out);
        if (prompt && state === "off") {
            authProfile = preferred;
            authPrompt = prompt;
        }
    }

    Process {
        running: true
        command: ["sh", "-c", "command -v \"$0\" >/dev/null 2>&1", root.cli]
        onExited: code => {
            root.installed = code === 0;
            if (root.installed)
                root.refresh();
        }
    }

    CliProcess {
        id: listProc

        cli: root.cli
        onDone: (out, code) => root.listDone(out, code)
    }

    CliProcess {
        id: startProc

        cli: root.cli
        onDone: (out, code) => root.startDone(out, code)
    }

    CliProcess {
        id: stopProc

        cli: root.cli
        onDone: (out, code) => root.stopDone(out, code)
    }

    CliProcess {
        id: logsProc

        cli: root.cli
        onDone: out => root.logsDone(out)
    }
}
