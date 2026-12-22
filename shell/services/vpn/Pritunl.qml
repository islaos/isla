pragma ComponentBehavior: Bound

// Pritunl through its CLI: profiles, active connection state, connect with optional PIN/OTP and disconnect.
import QtQuick
import Quickshell
import Quickshell.Io
import qs.services.state
import "parts"
import "pritunl.js" as PritunlParse

// Status comes from `pritunl-client list -j`. A profile that uses PIN/OTP
// starts without a password first (using any cached token); if it drops
// back to off with AUTH_FAILED in its logs, `authProfile` and `authPrompt`
// open the inline password form in the VPN card.
Scope {
    id: root

    // ISLA_PRITUNL points the sandbox at a fake pritunl-client script.
    readonly property string cli: Quickshell.env("ISLA_PRITUNL") || "pritunl-client" // i18n: not text

    readonly property bool installed: status.installed
    // "off", "connecting", "on" or "disconnecting".
    property alias state: status.state
    readonly property bool on: state === "on"
    readonly property bool busy: state === "connecting" || state === "disconnecting"
    property alias profiles: status.profiles
    property alias activeId: status.activeId
    property alias profileName: status.profileName
    property alias shortName: status.shortName
    property alias server: status.server
    property alias ip: status.ip
    property alias target: status.target
    property alias since: status.since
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

    property alias pendingAuthCheck: status.pendingAuthCheck

    function name(id) {
        return profiles.find(p => p.id === id)?.name ?? "";
    }

    function connect(id, password) {
        const wanted = id || preferred;
        if (!wanted)
            return;
        IslaState.setIslandPref("vpnPritunlProfile", wanted);
        cancelAuth();
        status.connecting(wanted, name(wanted));
        startProc.start(password ? ["start", wanted, "-p", password] : ["start", wanted]);
    }

    function submitAuth(password) {
        if (authProfile && password)
            connect(authProfile, password);
    }

    function cancelAuth() {
        authProfile = "";
        authPrompt = "";
        error = "";
    }

    function disconnect() {
        const id = activeId || target || preferred;
        cancelAuth();
        pendingAuthCheck = "";
        if (!id) {
            state = "off";
            return;
        }
        state = "disconnecting";
        target = "";
        if (stopProc.running)
            return;
        status.bump();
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
        status.refresh();
    }

    function done(out, code, verb) {
        status.bump();
        if (code !== 0) {
            if (verb === "start")
                pendingAuthCheck = "";
            error = PritunlParse.errorLine(out) || "pritunl-" + verb + "-failed"; // i18n: not text
        }
        refresh();
    }

    PritunlStatus {
        id: status

        cli: root.cli
        working: root.working()
        onConnected: {
            root.authProfile = "";
            root.authPrompt = "";
        }
        onLogs: out => {
            const prompt = PritunlParse.authPrompt(out);
            if (prompt && root.state === "off") {
                root.authProfile = root.preferred;
                root.authPrompt = prompt;
            }
        }
    }

    CliProcess {
        id: startProc

        cli: root.cli
        onDone: (out, code) => root.done(out, code, "start")
    }

    CliProcess {
        id: stopProc

        cli: root.cli
        onDone: (out, code) => root.done(out, code, "stop")
    }
}
