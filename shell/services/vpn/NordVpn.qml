pragma ComponentBehavior: Bound

// NordVPN through its CLI: connection state, country list, account, connect, disconnect and login.
import QtQuick
import Quickshell
import Quickshell.Io
import qs.services.state
import "parts"
import "nordvpn.js" as Nord

// One connect runs at a time; a newer one waits for it and wins.
// disconnect() runs at once and cancels a connect in flight.
Scope {
    id: root

    // ISLA_NORDVPN points the sandbox at tools/vpn/fake-nordvpn.sh.
    readonly property string cli: Quickshell.env("ISLA_NORDVPN") || "nordvpn" // i18n: not text

    property bool installed: false
    readonly property bool accountKnown: account.known
    readonly property bool loggedIn: account.loggedIn
    readonly property bool loginPending: account.pending
    // "off", "connecting", "on" or "disconnecting".
    readonly property bool on: state === "on"
    readonly property bool busy: state === "connecting" || state === "disconnecting"
    property alias state: status.state
    property alias country: status.country
    property alias city: status.city
    property alias server: status.server
    property alias hostname: status.hostname
    property alias ip: status.ip
    property alias countryId: status.countryId
    property alias target: status.target
    property alias since: status.since
    property alias received: status.received
    property alias sent: status.sent
    property alias countries: status.countries
    property string error: ""
    readonly property string preferred: IslaState.vpnCountry
    readonly property var recent: IslaState.vpnRecent

    function name(id) {
        return id ? Nord.displayName(id) : qsTrId("vpn.nordVpn.fastestServer");
    }

    function connect(id) {
        const wanted = id || "";
        IslaState.setIslandPref("vpnCountry", wanted);
        if (wanted)
            IslaState.setIslandPref("vpnRecent", [wanted].concat(recent.filter(r => r !== wanted)).slice(0, 4));
        error = "";
        status.connecting(wanted);
        run.connect(wanted);
    }

    function disconnect() {
        error = "";
        status.disconnecting();
        run.disconnect();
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
        if (installed)
            status.refresh();
    }

    function loadCountries() {
        status.loadCountries();
    }

    function working() {
        return run.running;
    }

    function fail(out) {
        if (Nord.notLoggedIn(out))
            account.loggedOut();
        else
            error = Nord.errorLine(out) || "nordvpn-failed"; // i18n: not text
    }

    NordRun {
        id: run

        cli: root.cli
        onStarted: status.bump()
        onSettled: root.refresh()
        onFailed: out => root.fail(out)
    }

    NordStatus {
        id: status

        cli: root.cli
        working: run.running
    }

    VpnAccount {
        id: account

        cli: root.cli
        onFailed: message => root.error = message
        onLoggedInChanged: {
            if (account.loggedIn && !root.countries.length)
                root.loadCountries();
        }
    }

    Process {
        running: true
        command: ["sh", "-c", "command -v \"$0\" >/dev/null 2>&1", root.cli] // i18n: not text
        onExited: code => {
            root.installed = code === 0;
            if (!root.installed)
                return;
            account.check();
            root.loadCountries();
            root.refresh();
        }
    }
}
