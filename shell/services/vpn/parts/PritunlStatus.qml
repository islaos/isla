pragma ComponentBehavior: Bound

// What `pritunl-client list -j` says: the profiles, which one is connecting or on, its server, address and uptime, and (once a connect fell back to off) the logs that tell whether it wants a PIN or OTP.
import QtQuick
import ".."
import Quickshell
import Quickshell.Io
import "../pritunl.js" as PritunlParse

Scope {
    id: root

    // The CLI to run (Pritunl's `cli`).
    required property string cli
    // A start or stop is running: a list read now would be stale.
    property bool working: false

    property bool installed: false
    // "off", "connecting", "on" or "disconnecting".
    property string state: "off" // i18n: not text
    property var profiles: []
    property string activeId: ""
    property string profileName: ""
    property string shortName: ""
    property string server: ""
    property string ip: ""
    property string target: ""
    property real since: 0
    property string pendingAuthCheck: ""

    // The active profile is on (a pending auth prompt is moot).
    signal connected
    // The logs of the profile that fell back to off.
    signal logs(string out)

    function bump() {
        gate.bump();
    }

    // A connect to profile `id` (named `name`) was just started.
    function connecting(id, name) {
        pendingAuthCheck = id;
        state = "connecting";
        target = activeId = id;
        profileName = name;
        shortName = PritunlParse.shortName(name);
        gate.bump();
    }

    function refresh() {
        if (installed && gate.take(listProc.running))
            listProc.start(["list", "-j"]);
    }

    function listDone(out, code) {
        if (code === 0 && gate.current && !working)
            applyList(PritunlParse.profiles(out));
        if (gate.repeat())
            refresh();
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
                connected();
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
        activeId = profileName = shortName = server = ip = target = "";
        since = 0;
        if (checkId && !logsProc.running)
            logsProc.start(["logs", checkId]);
    }

    PollGate {
        id: gate
    }

    Process {
        running: true
        command: ["sh", "-c", "command -v \"$0\" >/dev/null 2>&1", root.cli] // i18n: not text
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
        id: logsProc

        cli: root.cli
        onDone: out => root.logs(out)
    }
}
