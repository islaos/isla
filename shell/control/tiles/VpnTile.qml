// The VPN tile: NordVPN on or off (services/vpn) and the country it connects through; its chevron opens the VPN card.
import QtQuick
import qs.services.state
import qs.services.vpn

// Left out where the nordvpn CLI is not installed. Connecting counts as on
// (a click cancels it), its state line saying so. The chevron opens the
// VPN card from the Control center (ControlView.openVpn), so the card's
// back, Esc, push up and key return here.
TileDef {
    key: "vpn"
    title: qsTrId("control.vpnTile.vpn")
    available: Vpn.installed
    on: Vpn.on || Vpn.busy
    glyph: on ? Theme.glyph.vpnOn : Theme.glyph.vpnOff
    state: Vpn.state === "connecting" ? qsTrId("control.vpnTile.connecting") : Vpn.state === "disconnecting" ? qsTrId("control.vpnTile.turningOff") : Vpn.on ? (Vpn.country || qsTrId("control.vpnTile.on")) : qsTrId("control.vpnTile.off")
    detailLabel: qsTrId("control.vpnTile.vpnCard")
    settingsSection: "network"

    function toggle() {
        Vpn.toggle();
    }

    function detail(view) {
        view.openVpn();
    }
}
