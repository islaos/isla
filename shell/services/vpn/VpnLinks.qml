// VPN tunnels coming and going (nordlynx, nordtun, tun*, wg* and their routes), from `ip -o monitor link route`: one blocked process, no polling, `changed` on each burst.
import QtQuick
import Quickshell
import Quickshell.Io

// nordvpnd creates its interface on connect and deletes it on disconnect,
// a drop it gives up on included, whoever ran the command. With Meshnet on
// the interface stays up while the VPN is off, but the VPN's default
// route through it still comes and goes with the connection, so routes
// through a nord device count too. `ip monitor` prints only when a link
// or route changes, so it sleeps between events; lines of other devices
// (Wi-Fi, docker) are dropped here with one test each. A burst (created,
// up, addresses, routes) becomes one `changed` 300 ms after its last line,
// and one more 2 s after its first: nordvpnd tears down DNS and the
// firewall after the link, so the first read may still see the old state.
// It dies with the island (setpriv's parent death signal). `alive` goes
// false if the monitor cannot run or ends: Vpn.qml polls again then.
// ISLA_NORDVPN_IP stands in for `ip` (the sandbox's fake-nordvpn.sh).
Scope {
    id: root

    readonly property bool alive: monitor.running
    property bool enabled: false

    signal changed

    Process {
        id: monitor

        running: root.enabled
        command: ["setpriv", "--pdeathsig", "TERM", Quickshell.env("ISLA_NORDVPN_IP") || "ip", "-o", "monitor", "link", "route"] // i18n: not text
        stdout: SplitParser {
            onRead: line => {
                // A link line ("7: nordlynx: <...", "8: tun0: <...") or a route line ("default dev tun0").
                if (/^(Deleted\s+)?\d+:\s+(nord(lynx|tun)|tun\d+|wg\d+)[:@]|\sdev\s+(nord(lynx|tun)|tun\d+|wg\d+)(\s|$)/.test(line)) {
                    settle.restart();
                    if (!confirm.running)
                        confirm.start();
                }
            }
        }
        // i18n: not text
        onExited: code => console.warn("isla: the VPN's link monitor ended (" + code + "), its status is polled instead")
    }

    Timer {
        id: settle

        interval: 300
        onTriggered: root.changed()
    }

    Timer {
        id: confirm

        interval: 2000
        onTriggered: root.changed()
    }
}
