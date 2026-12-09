pragma Singleton
pragma ComponentBehavior: Bound

// VPN service facade over NordVPN and Pritunl: unified state, provider switching, link monitoring and polling.
import QtQuick
import Quickshell
import qs.services.core
import qs.services.state

// Exposes whichever provider is selected ("nordvpn" or "pritunl"), falling
// back to the only installed one. When the other provider connects while
// the current one is off, `vpnProvider` follows it once so the pill, tile
// and card immediately reflect the active tunnel while still letting the
// user switch tabs freely in the card.
Singleton {
    id: root

    readonly property bool nordInstalled: nord.installed
    readonly property bool pritunlInstalled: pritunl.installed
    readonly property bool installed: nord.installed || pritunl.installed
    readonly property bool hasMultiple: nord.installed && pritunl.installed

    readonly property string provider: {
        if (!nord.installed && pritunl.installed)
            return "pritunl";
        if (nord.installed && !pritunl.installed)
            return "nordvpn";
        return IslaState.vpnProvider === "pritunl" ? "pritunl" : "nordvpn";
    }
    readonly property bool isPritunl: provider === "pritunl"
    readonly property string providerName: isPritunl ? "Pritunl" : "NordVPN"

    readonly property bool accountKnown: isPritunl ? true : nord.accountKnown
    readonly property bool loggedIn: isPritunl ? true : nord.loggedIn
    readonly property bool loginPending: isPritunl ? false : nord.loginPending
    readonly property string state: isPritunl ? pritunl.state : nord.state
    readonly property bool on: state === "on"
    readonly property bool busy: state === "connecting" || state === "disconnecting"
    readonly property string country: isPritunl ? pritunl.shortName : nord.country
    readonly property string city: isPritunl ? (pritunl.profileName !== pritunl.shortName ? pritunl.profileName : "") : nord.city
    readonly property string server: isPritunl ? pritunl.server : nord.server
    readonly property string hostname: isPritunl ? pritunl.server : nord.hostname
    readonly property string ip: isPritunl ? pritunl.ip : nord.ip
    readonly property string countryId: isPritunl ? pritunl.activeId : nord.countryId
    readonly property string target: isPritunl ? pritunl.target : nord.target
    readonly property real since: isPritunl ? pritunl.since : nord.since
    readonly property string received: isPritunl ? "" : nord.received
    readonly property string sent: isPritunl ? "" : nord.sent
    readonly property var countries: nord.countries
    readonly property var profiles: pritunl.profiles
    readonly property string preferred: isPritunl ? pritunl.preferred : nord.preferred
    readonly property var recent: nord.recent
    readonly property string error: isPritunl ? pritunl.error : nord.error
    readonly property string authProfile: isPritunl ? pritunl.authProfile : ""
    readonly property string authPrompt: isPritunl ? pritunl.authPrompt : ""

    // Views showing the card (VpnWatch): they keep the 10 s poll on.
    property int watchers: 0

    function selectProvider(p) {
        if (p !== "nordvpn" && p !== "pritunl")
            return;
        IslaState.setIslandPref("vpnProvider", p);
        refresh();
    }

    function name(id) {
        return isPritunl ? pritunl.name(id) : nord.name(id);
    }

    function connect(id, password) {
        if (isPritunl)
            pritunl.connect(id, password || "");
        else
            nord.connect(id);
    }

    function disconnect() {
        if (isPritunl)
            pritunl.disconnect();
        else
            nord.disconnect();
    }

    function toggle() {
        if (isPritunl)
            pritunl.toggle();
        else
            nord.toggle();
    }

    function login() {
        nord.login();
    }

    function submitAuth(password) {
        pritunl.submitAuth(password);
    }

    function cancelAuth() {
        pritunl.cancelAuth();
    }

    function refresh() {
        if (nord.installed)
            nord.refresh();
        if (pritunl.installed)
            pritunl.refresh();
    }

    NordVpn {
        id: nord

        onOnChanged: {
            if (nord.on && !pritunl.on && !pritunl.busy && root.provider !== "nordvpn")
                IslaState.setIslandPref("vpnProvider", "nordvpn");
        }
    }

    Pritunl {
        id: pritunl

        onOnChanged: {
            if (pritunl.on && !nord.on && !nord.busy && root.provider !== "pritunl")
                IslaState.setIslandPref("vpnProvider", "pritunl");
        }
    }

    VpnLinks {
        id: links

        enabled: root.installed
        onChanged: {
            if (nord.installed && !nord.working())
                nord.refresh();
            if (pritunl.installed && !pritunl.working())
                pritunl.refresh();
        }
    }

    Connections {
        target: IslaSystem

        function onResumed() {
            root.refresh();
        }
    }

    Timer {
        interval: (nord.busy || pritunl.busy) ? 1000 : 10000
        running: root.installed && (nord.busy || pritunl.busy || root.watchers > 0 || !links.alive)
        repeat: true
        onTriggered: {
            if (nord.installed && !nord.working())
                nord.refresh();
            if (pritunl.installed && !pritunl.working())
                pritunl.refresh();
        }
    }
}
