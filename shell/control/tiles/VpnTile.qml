// The VPN tile: NordVPN on or off (services/vpn) and the country it connects through; its chevron opens the VPN card.
import QtQuick
import qs.services.state
import qs.services.vpn

// Left out where the nordvpn CLI is not installed. Connecting counts as on
// (a click cancels it), its state line saying so. The chevron opens the
// VPN card from the Control center (deck.hub.run), so the card's back,
// Esc, push up and key return here.
TileDef {
    key: "vpn"
    title: "VPN"
    available: Vpn.installed
    on: Vpn.on || Vpn.busy
    glyph: on ? Theme.glyph.vpnOn : Theme.glyph.vpnOff
    state: Vpn.state === "connecting" ? "Connecting" : Vpn.state === "disconnecting" ? "Turning off" : Vpn.on ? (Vpn.country || "On") : "Off"
    detailLabel: "VPN card"

    function toggle() {
        Vpn.toggle();
    }

    function detail(view) {
        const d = view.deck;
        d.hub.run(() => d.open({
                key: "vpn",
                id: "vpn",
                kind: "glance",
                data: null
            }), "control");
    }
}
