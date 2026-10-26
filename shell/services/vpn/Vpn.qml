pragma Singleton
pragma ComponentBehavior: Bound

// NordVPN through its CLI: the connection's state and details, the countries, the account, and connect, disconnect and login.

import QtQuick
import Quickshell
import Quickshell.Io
import qs.services.core
import qs.services.state
import "nordvpn.js" as Nord

// Status is read when the tunnel's link comes or goes (VpnLinks), on a
// resume, after each command, and polled only every second while the state
// is busy and every 10 s while a view holds a VpnWatch (the card) or the
// link monitor is down. Never while a connect or disconnect runs: a poll
// that overlaps one is discarded, so a stale "Disconnected" never undoes
// the optimistic state.
// One connect runs at a time; a newer one waits for it and wins.
// disconnect() runs at once and cancels a connect in flight.
Singleton {
    id: root

    // ISLA_NORDVPN points the sandbox at tools/vpn/fake-nordvpn.sh.
    readonly property string cli: Quickshell.env("ISLA_NORDVPN") || "nordvpn"

    property bool installed: false
    readonly property bool accountKnown: account.known
    readonly property bool loggedIn: account.loggedIn
    readonly property bool loginPending: account.pending
    // "off", "connecting", "on" or "disconnecting".
    property string state: "off"
    readonly property bool on: state === "on"
    readonly property bool busy: state === "connecting" || state === "disconnecting"
    property string country: ""
    property string city: ""
    property string server: ""
    property string hostname: ""
    property string ip: ""
    // The connected country's id ("United_States"); while connecting, the target.
    property string countryId: ""
    // The id being connected to ("" = fastest server).
    property string target: ""
    // When the connection started (ms since the epoch), 0 unless on.
    property real since: 0
    property string received: ""
    property string sent: ""
    // [{ id: "United_States", name: "United States" }], sorted by name.
    property var countries: []
    property string error: ""
    readonly property string preferred: IslaState.vpnCountry
    readonly property var recent: IslaState.vpnRecent

    // Private: the connect waiting for the running one (null: none),
    // whether a disconnect cancelled the running one, a poll to run when
    // the current one ends, and a counter bumped as commands start and end
    // (a poll that saw it change is stale).
    property var queued: null
    property bool cancelled: false
    property bool pollAgain: false
    property int commands: 0
    property int pollFrom: 0
    // Views showing the card (VpnWatch): they keep the 10 s poll on.
    property int watchers: 0

    // "United_States" -> "United States"; "" -> "Fastest server".
    function name(id) {
        return id ? Nord.displayName(id) : "Fastest server";
    }

    function connect(id) {
        const wanted = id || "";
        IslaState.setIslandPref("vpnCountry", wanted);
        if (wanted)
            IslaState.setIslandPref("vpnRecent", [wanted].concat(recent.filter(r => r !== wanted)).slice(0, 4));
        error = "";
        apply(Nord.status(""));
        state = "connecting";
        target = wanted;
        countryId = wanted;
        if (working())
            queued = wanted;
        else
            startConnect(wanted);
    }

    function disconnect() {
        error = "";
        queued = null;
        state = "disconnecting";
        target = "";
        countryId = "";
        if (disconnectProc.running)
            return;
        cancelled = connectProc.running;
        commands++;
        disconnectProc.start(["disconnect"]);
    }

    function toggle() {
        if (on || busy)
            disconnect();
        else
            connect(preferred);
    }

    function login() {
        error = "";
        account.login();
    }

    function refresh() {
        if (!installed)
            return;
        if (statusProc.running) {
            pollAgain = true;
            return;
        }
        pollFrom = commands;
        statusProc.start(["status"]);
    }

    // Whether a connect or disconnect runs. Read through the getters, not
    // a binding: in a stream's end handler the Process is already done but
    // has not announced runningChanged yet.
    function working() {
        return connectProc.running || disconnectProc.running;
    }

    function startConnect(id) {
        queued = null;
        cancelled = false;
        commands++;
        connectProc.start(id ? ["connect", id] : ["connect"]);
    }

    // After a connect or disconnect: the queued connect, else a fresh status.
    function next() {
        commands++;
        if (queued !== null && !working())
            startConnect(queued);
        else
            refresh();
    }

    function connectDone(out, code) {
        if (code !== 0 && !cancelled && queued === null)
            fail(out);
        next();
    }

    function disconnectDone(out, code) {
        if (code !== 0 && !/not connected/i.test(out))
            fail(out);
        next();
    }

    // A logged-out account is no error line: the card asks to log in.
    function fail(out) {
        if (Nord.notLoggedIn(out))
            account.loggedOut();
        else
            error = Nord.errorLine(out) || "The VPN command failed";
    }

    function statusDone(out) {
        if (pollFrom === commands && !working())
            apply(Nord.status(out));
        if (pollAgain) {
            pollAgain = false;
            refresh();
        }
    }

    function apply(s) {
        state = s.state;
        country = s.country;
        city = s.city;
        server = s.server;
        hostname = s.hostname;
        ip = s.ip;
        received = s.received;
        sent = s.sent;
        countryId = s.state === "on" ? idOf(s.country) : s.state === "connecting" ? target : "";
        if (s.state !== "connecting")
            target = "";
        const start = s.state === "on" ? Date.now() - s.uptime * 1000 : 0;
        // Keeps the start steady across polls (each one rounds the uptime).
        since = start && since && Math.abs(start - since) < 5000 ? since : start;
    }

    // A display name from status ("Bosnia and Herzegovina") as its id in
    // the countries list, matched without case.
    function idOf(display) {
        const id = String(display).replace(/ /g, "_");
        const hit = countries.find(c => c.id.toLowerCase() === id.toLowerCase());
        return hit ? hit.id : id;
    }

    function loadCountries() {
        if (!countriesProc.running)
            countriesProc.start(["countries"]);
    }

    function countriesDone(out, code) {
        if (code !== 0)
            return;
        countries = Nord.countries(out);
        if (on)
            countryId = idOf(country);
    }

    VpnAccount {
        id: account

        cli: root.cli
        onFailed: message => root.error = message
        // A list that failed while logged out loads once the login lands.
        onLoggedInChanged: {
            if (account.loggedIn && !root.countries.length)
                root.loadCountries();
        }
    }

    // Whether the CLI exists, once; a missing one only leaves `installed` false.
    Process {
        running: true
        command: ["sh", "-c", "command -v \"$0\" >/dev/null 2>&1", root.cli]
        onExited: code => {
            root.installed = code === 0;
            if (!root.installed)
                return;
            account.check();
            root.loadCountries();
            root.refresh();
        }
    }

    CliProcess {
        id: statusProc

        cli: root.cli
        onDone: out => root.statusDone(out)
    }

    CliProcess {
        id: connectProc

        cli: root.cli
        onDone: (out, code) => root.connectDone(out, code)
    }

    CliProcess {
        id: disconnectProc

        cli: root.cli
        onDone: (out, code) => root.disconnectDone(out, code)
    }

    CliProcess {
        id: countriesProc

        cli: root.cli
        onDone: (out, code) => root.countriesDone(out, code)
    }

    VpnLinks {
        id: links

        enabled: root.installed
        onChanged: {
            if (!root.working())
                root.refresh();
        }
    }

    Connections {
        target: IslaSystem

        function onResumed() {
            root.refresh();
        }
    }

    Timer {
        interval: root.busy ? 1000 : 10000
        running: root.installed && (root.busy || root.watchers > 0 || !links.alive)
        repeat: true
        onTriggered: {
            if (!root.working())
                root.refresh();
        }
    }
}
