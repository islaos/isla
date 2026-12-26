// The VPN glance: NordVPN's state in the pill and a bubble, the card that turns it on or off and picks the country, its quick actions.
import QtQuick
import qs.glances.kit
import qs.services.vpn
import "actions.js" as Actions
import "words.js" as Words

// Shown wherever the nordvpn CLI is installed (Vpn.installed).
GlanceDef {
    name: "vpn" // i18n: not text
    label: "VPN" // i18n: not text
    glyph: Words.glyph("on")
    available: Vpn.installed
    row: Component {
        VpnRow {}
    }
    mini: Component {
        VpnMini {}
    }
    card: Component {
        VpnCard {}
    }
    sizes: ["S", "Wide", "Large"] // i18n: not text
    widget: Component {
        VpnWidget {}
    }

    function menuHead(entry) {
        return Actions.head(Vpn);
    }

    function actions(entry) {
        return Actions.rows(Vpn);
    }
}
